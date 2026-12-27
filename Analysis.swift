import AVFoundation
import SoundAnalysis

// Isolate ML inference from capture and disk I/O. Never queue unbounded audio.
final class SoundCheck:NSObject,SNResultsObserving {
    let queue=DispatchQueue(label:"studio.sound",qos:.utility)
    let pending=DispatchSemaphore(value:64)
    let fmt=AVAudioFormat(standardFormatWithSampleRate:rate,channels:1)!
    var frame:Int64=0
    var analyser:SNAudioStreamAnalyzer?
    let result:(String,Double)->Void
    init(_ callback:@escaping(String,Double)->Void){
        result=callback
        super.init()
        queue.async { [weak self] in
            guard let self else{return}
            do {
                let r=try SNClassifySoundRequest(classifierIdentifier:.version1)
                r.windowDuration=CMTime(seconds:0.6,preferredTimescale:48000)
                let a=SNAudioStreamAnalyzer(format:self.fmt)
                try a.add(r,withObserver:self);self.analyser=a
            }catch {self.result("Unavailable",0)}
        }
    }
    func feed(_ x:[Float]){
        guard pending.wait(timeout:.now()) == .success else{return}
        queue.async { [weak self] in
            guard let self else{return}
            defer{self.pending.signal()}
            guard let a=self.analyser,let b=AVAudioPCMBuffer(pcmFormat:self.fmt,frameCapacity:AVAudioFrameCount(x.count)) else{return}
            b.frameLength=b.frameCapacity
            x.withUnsafeBufferPointer{b.floatChannelData![0].update(from:$0.baseAddress!,count:x.count)}
            a.analyze(b,atAudioFramePosition:self.frame);self.frame+=Int64(x.count)
        }
    }
    func request(_ request:SNRequest,didProduce value:SNResult) {
        guard let r=value as? SNClassificationResult,let top=r.classifications.first else{return}
        result(top.identifier.replacingOccurrences(of:"_",with:" "),top.confidence)
    }
    func end(){queue.async{self.analyser?.removeAllRequests();self.analyser=nil}}
}

// Read the actual virtual device independently. No monitor samples are mixed back.
final class ReturnCheck:NSObject,AVCaptureAudioDataOutputSampleBufferDelegate {
    let session=AVCaptureSession()
    let queue=DispatchQueue(label:"studio.return")
    let result:(Double)->Void
    var last=0.0,peak = -120.0
    init(_ callback:@escaping(Double)->Void) {result=callback}
    func start(_ mode:String)throws {
        let ds=AVCaptureDevice.DiscoverySession(deviceTypes:[.microphone,.external],mediaType:.audio,position:.unspecified).devices
        guard let d=ds.first(where:{mode=="BlackHole" ? $0.localizedName.lowercased()=="blackhole 2ch":$0.uniqueID==virtualUID}) else{throw error("Virtual input is not visible to AVFoundation yet. Check the input picker in your calling app.")}
        let input=try AVCaptureDeviceInput(device:d),output=AVCaptureAudioDataOutput()
        guard session.canAddInput(input) else{throw error("Cannot check this virtual input.")};session.addInput(input)
        guard session.canAddOutput(output) else{throw error("Cannot monitor the virtual signal.")};session.addOutput(output)
        output.audioSettings=[AVFormatIDKey:kAudioFormatLinearPCM,AVSampleRateKey:rate,AVNumberOfChannelsKey:1,AVLinearPCMBitDepthKey:32,AVLinearPCMIsFloatKey:true,AVLinearPCMIsBigEndianKey:false,AVLinearPCMIsNonInterleaved:false]
        output.setSampleBufferDelegate(self,queue:queue);session.startRunning()
    }
    func captureOutput(_ output:AVCaptureOutput,didOutput buffer:CMSampleBuffer,from connection:AVCaptureConnection){
        guard let data=buffer.dataBuffer,buffer.numSamples>0 else{return}
        var x=[Float](repeating:0,count:buffer.numSamples)
        guard x.withUnsafeMutableBytes({CMBlockBufferCopyDataBytes(data,atOffset:0,dataLength:$0.count,destination:$0.baseAddress!)})==0 else{return}
        peak=max(peak,stats(x).0)
        let now=ProcessInfo.processInfo.systemUptime
        if now-last>0.18 {result(peak);last=now;peak = -120}
    }
    func end(){session.stopRunning()}
}
