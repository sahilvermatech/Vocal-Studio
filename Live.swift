import Foundation
import CoreAudio
import AVFoundation

func property(_ key:AudioObjectPropertySelector)->AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector:key,mScope:kAudioObjectPropertyScopeGlobal,mElement:0)
}
func lookup(_ uid:String)->AudioDeviceID {
    var key=property(kAudioHardwarePropertyTranslateUIDToDevice),id:UInt32=0,n:UInt32=4
    var s=uid as CFString
    _=withUnsafePointer(to:&s){AudioObjectGetPropertyData(1,&key,UInt32(MemoryLayout<CFString>.size),$0,&n,&id)}
    return id
}
func check(_ status:OSStatus,_ message:String)throws {
    if status != noErr {throw error("\(message) (Core Audio \(status)).")}
}
let virtualUID="local.vocalstudio.tapped-input.v1.\(getuid())"
final class Route {
    let engine=AVAudioEngine(),player=AVAudioPlayerNode()
    let mono=AVAudioFormat(standardFormatWithSampleRate:rate,channels:1)!
    var tap:AudioObjectID=0,aggregate:AudioObjectID=0
    var queued=0
    let lock=NSLock()
    let mode:String
    init(_ mode:String)throws {
        self.mode=mode
        do {
            if mode=="BlackHole" {
                let devices=AVCaptureDevice.DiscoverySession(deviceTypes:[.microphone,.external],mediaType:.audio,position:.unspecified).devices
                guard let uid=devices.first(where:{$0.localizedName.lowercased().contains("blackhole 2ch")})?.uniqueID,let au=engine.outputNode.audioUnit else {throw error("Install BlackHole 2ch first or use Vocal Studio Mic.")}
                var dev=lookup(uid)
                guard dev != 0 else {throw error("BlackHole 2ch is unavailable.")}
                try check(AudioUnitSetProperty(au,kAudioOutputUnitProperty_CurrentDevice,kAudioUnitScope_Global,0,&dev,4),"Couldn’t select BlackHole")
            }
            guard engine.outputNode.outputFormat(forBus:0).sampleRate>0 else {throw error("Connect an audio output and try again.")}
            engine.attach(player);engine.connect(player,to:engine.mainMixerNode,format:mono)
            try engine.start();player.play()
            if mode=="Virtual" {
                var addr=property(kAudioHardwarePropertyTranslatePIDToProcessObject)
                var pid=getpid(),processID:UInt32=0,size:UInt32=4
                try check(AudioObjectGetPropertyData(1,&addr,4,&pid,&size,&processID),"Can’t find the studio output")
                guard processID != 0 else {throw error("The studio output isn’t ready yet.")}
                let desc=CATapDescription(monoMixdownOfProcesses:[processID])
                desc.name="Vocal Studio • Voice";desc.isPrivate=false;desc.muteBehavior = .muted
                if #available(macOS 26,*) {desc.isProcessRestoreEnabled=false}
                try check(AudioHardwareCreateProcessTap(desc,&tap),"Allow audio capture in Privacy & Security and retry")
                let old=lookup(virtualUID)
                if old != 0 {try check(AudioHardwareDestroyAggregateDevice(old),"Couldn’t clear previous route")}
                let config:Json=[kAudioAggregateDeviceNameKey:"Vocal Studio Mic",kAudioAggregateDeviceUIDKey:virtualUID,kAudioAggregateDeviceIsPrivateKey:false,kAudioAggregateDeviceIsStackedKey:false,kAudioAggregateDeviceTapAutoStartKey:true,kAudioAggregateDeviceTapListKey:[[kAudioSubTapUIDKey:desc.uuid.uuidString,kAudioSubTapDriftCompensationKey:true] as Json]]
                try check(AudioHardwareCreateAggregateDevice(config as CFDictionary,&aggregate),"Unable to create Vocal Studio Mic")
                var address=property(kAudioDevicePropertyStreams)
                address.mScope=kAudioObjectPropertyScopeInput
                for _ in 0..<20 {
                    var count:UInt32=0
                    if AudioObjectGetPropertyDataSize(aggregate,&address,0,nil,&count)==0 && count>0 {return}
                    Thread.sleep(forTimeInterval:0.05)
                }
                throw error("The virtual input didn’t start. Check audio capture permission, or try BlackHole 2ch.")
            }
        } catch {stop();throw error}
    }
    func push(_ samples:[Float]) {
        let n=AVAudioFrameCount(samples.count)
        guard engine.isRunning,n>0,let b=AVAudioPCMBuffer(pcmFormat:mono,frameCapacity:n) else{return}
        lock.lock();if queued>7200 {lock.unlock();return};queued+=samples.count;lock.unlock()
        b.frameLength=n
        samples.withUnsafeBufferPointer {b.floatChannelData![0].update(from:$0.baseAddress!,count:Int(n))}
        player.scheduleBuffer(b,completionCallbackType:.dataRendered) { [weak self] _ in
            guard let self=self else{return};self.lock.lock();self.queued-=Int(n);self.lock.unlock()
        }
    }
    func stop(){
        player.stop();engine.stop()
        if aggregate != 0 {_=AudioHardwareDestroyAggregateDevice(aggregate);aggregate=0}
        if tap != 0 {_=AudioHardwareDestroyProcessTap(tap);tap=0}
    }
}

final class Live:NSObject,AVCaptureAudioDataOutputSampleBufferDelegate {
    let q=DispatchQueue(label:"studio.audio",qos:.userInitiated)
    let send:(String,Json)->Void
    var sounds:SoundCheck?,returnCheck:ReturnCheck?
    func startCheck() throws {
        guard let r=route,r.mode != "Monitor" else{throw error("Start your virtual microphone first.")}
        returnCheck?.end()
        let test=ReturnCheck{[weak self] peak in self?.send("returnMeter",["peak":peak])}
        try test.start(r.mode);returnCheck=test
        q.asyncAfter(deadline:.now()+8){ [weak self,weak test] in
            guard let self,let test,self.returnCheck===test else{return}
            test.end();self.returnCheck=nil;self.send("checkDone",[:])
        }
    }
    func stopRoute(){
        returnCheck?.end();returnCheck=nil;route?.stop();route=nil
    }
    var session:AVCaptureSession?,mic:AVCaptureDevice?,route:Route?,cal:Calibration?
    let strip=Strip([:])
    var raw:Wave?,wet:Wave?,folder:URL?,paused=false
    var last=0.0,started=0.0,meter=0.0
    var loud = -120.0,rms = -120.0,history=[Double]()
    init(_ send:@escaping(String,Json)->Void){self.send=send}
    func state() {
        send("live",["on":session != nil,"mic":mic?.localizedName ?? "","id":mic?.uniqueID ?? "","route":route?.mode ?? "Off","rec":raw != nil,"pause":paused,"cal":cal != nil,"seconds":Double(raw?.count ?? 0)/rate])
    }
    func connect(_ device:AVCaptureDevice)throws {
        if raw != nil {throw error("Finish this recording first.")}
        stop()
        let s=AVCaptureSession(),i=try AVCaptureDeviceInput(device:device),o=AVCaptureAudioDataOutput()
        guard s.canAddInput(i) else {throw error("Can’t open that mic. Check Sound settings.")};s.addInput(i)
        guard s.canAddOutput(o) else {throw error("Can’t start mic capture.")};s.addOutput(o)
        o.audioSettings=[AVFormatIDKey:kAudioFormatLinearPCM,AVSampleRateKey:rate,AVNumberOfChannelsKey:1,AVLinearPCMBitDepthKey:32,AVLinearPCMIsFloatKey:true,AVLinearPCMIsBigEndianKey:false,AVLinearPCMIsNonInterleaved:false]
        o.setSampleBufferDelegate(self,queue:q)
        s.startRunning()
        guard s.isRunning else {throw error("Input didn’t start. Check Microphone access in System Settings.")}
        sounds=SoundCheck{ [weak self] label,confidence in self?.send("sound",["label":label,"confidence":confidence]) }
        session=s;mic=device;started=ProcessInfo.processInfo.systemUptime;last=0;history=[];state()
    }
    func start(_ url:URL,_ info:Json)throws {
        guard session != nil,last>0,raw==nil,cal==nil else {throw error("Wait for the mic check to finish before recording.")}
        try FileManager.default.createDirectory(at:url,withIntermediateDirectories:true)
        try JSONSerialization.data(withJSONObject:info).write(to:url.appendingPathComponent("take.json"),options:.atomic)
        try Data().write(to:url.appendingPathComponent("recording"))
        let a=try Wave(url.appendingPathComponent("Original.wav"))
        wet=try Wave(url.appendingPathComponent("Studio.wav"));raw=a;folder=url;paused=false;state()
    }
    func finish() {
        guard let url=folder else{return}
        do {
            try raw?.close();try wet?.close()
            try FileManager.default.removeItem(at:url.appendingPathComponent("recording"))
        }catch {send("error",["text":error.localizedDescription])}
        raw=nil;wet=nil;folder=nil;paused=false;state();send("saved",["id":url.lastPathComponent])
    }
    func stop() {
        finish();stopRoute();sounds?.end();sounds=nil;cal=nil;session?.stopRunning();session=nil;mic=nil;last=0;state()
    }
    func watch() {
        guard let d=mic else{return}
        if !d.isConnected || session?.isRunning != true || ProcessInfo.processInfo.systemUptime-max(last,started)>4 {
            stop();send("error",["text":"Signal stopped. Check the cable and mic permission, then reconnect. Any pending take was closed."])
        } else if let r=route,!r.engine.isRunning {
            stopRoute();state();send("error",["text":"The output changed. Reconnect monitoring or the virtual mic."])
        }
    }
    func captureOutput(_ output:AVCaptureOutput,didOutput buffer:CMSampleBuffer,from connection:AVCaptureConnection) {
        guard session?.outputs.first === output,let format=buffer.formatDescription?.audioStreamBasicDescription,format.mSampleRate==rate,format.mChannelsPerFrame==1,format.mBitsPerChannel==32,format.mFormatFlags & kAudioFormatFlagIsFloat != 0,let b=buffer.dataBuffer else{return}
        let count=buffer.numSamples
        guard count>0,b.dataLength>=count*4 else{return}
        var samples=[Float](repeating:0,count:count)
        let status=samples.withUnsafeMutableBytes{CMBlockBufferCopyDataBytes(b,atOffset:0,dataLength:count*4,destination:$0.baseAddress!)}
        if status != 0 {return}
        last=ProcessInfo.processInfo.systemUptime
        sounds?.feed(samples)
        let y=strip.run(samples)
        route?.push(y)
        if !paused,let a=raw,let w=wet {
            do {try a.append(samples);try w.append(y)} catch {finish();send("error",["text":error.localizedDescription])}
        }
        if cal != nil {
            cal?.add(samples)
            if let c=cal,c.frames>=864000 {
                cal=nil;state()
                do {send("profile",try c.result())}catch {send("error",["text":error.localizedDescription])}
            }
        }
        let v=stats(samples);loud=max(loud,v.0);rms=max(rms,v.1)
        if last-meter>0.045 {
            history.append(rms);if history.count>160 {history.removeFirst()}
            let floor=history.sorted()[history.count/10]
            send("meter",["in":loud,"rms":rms,"out":stats(y).0,"floor":floor,"bands":spectrum(y),"elapsed":Double(raw?.count ?? 0)/rate,"cal":Double(cal?.frames ?? 0)/rate])
            meter=last;loud = -120;rms = -120
        }
    }
}
