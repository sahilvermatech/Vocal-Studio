import AppKit
import AVFoundation
import WebKit
import Speech
import UniformTypeIdentifiers

let root=fm.homeDirectoryForCurrentUser.appendingPathComponent("Music/Vocal Studio",isDirectory:true)
func devices()->[AVCaptureDevice] {
    AVCaptureDevice.DiscoverySession(deviceTypes:[.microphone,.external],mediaType:.audio,position:.unspecified).devices.filter{d in
        !["blackhole","vocal studio mic"].contains{d.localizedName.lowercased().contains($0)}
    }.sorted{ $0.localizedName.lowercased().contains("kreo") && !$1.localizedName.lowercased().contains("kreo") }
}
func readJSON(_ u:URL)->Json { (try? JSONSerialization.jsonObject(with:Data(contentsOf:u)) as? Json) ?? [:] }
func writeJSON(_ obj:Json,_ u:URL)throws {try JSONSerialization.data(withJSONObject:obj).write(to:u,options:.atomic)}
func free()->Double { (try? fm.attributesOfFileSystem(forPath:root.path)[.systemFreeSize] as? NSNumber)?.doubleValue ?? 0 }
func folders()->[URL] {
    ((try? fm.contentsOfDirectory(at:root,includingPropertiesForKeys:nil)) ?? []).filter{$0.lastPathComponent.hasPrefix("Take ") && fm.fileExists(atPath:$0.appendingPathComponent("take.json").path)}.sorted{$0.lastPathComponent>$1.lastPathComponent}
}
func newTake()->URL {
    let f=DateFormatter();f.dateFormat="yyyy-MM-dd HH.mm.ss"
    return root.appendingPathComponent("Take "+f.string(from:Date())+" "+UUID().uuidString.prefix(4))
}

final class Studio:NSObject,NSApplicationDelegate,WKScriptMessageHandler,WKNavigationDelegate {
    var window:NSWindow!,view:WKWebView!
    lazy var live=Live{[weak self] name,obj in self?.send(name,obj)}
    var tracks=[URL](),selected:URL?,player:AVAudioPlayer?,preview:URL?,playing=false,job=false
    var speech:SFSpeechRecognitionTask?,recognizer:SFSpeechRecognizer?
    var route="Off",recording=false
    let renderQ=DispatchQueue(label:"studio.export",qos:.userInitiated)
    let prefs=root.appendingPathComponent(".preferences.json")
    func applicationDidFinishLaunching(_ notification:Notification) {
        let main=NSMenu(),appMenu=NSMenu()
        let item=main.addItem(withTitle:"Vocal Studio",action:nil,keyEquivalent:"")
        main.setSubmenu(appMenu,for:item)
        appMenu.addItem(withTitle:"Quit Vocal Studio",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        let edit=NSMenu(title:"Edit")
        for (name,key) in [("Cut","x"),("Copy","c"),("Paste","v"),("Select All","a")] {
            edit.addItem(withTitle:name,action:Selector(name.lowercased().replacingOccurrences(of:" all",with:"All")+":"),keyEquivalent:key)
        }
        main.setSubmenu(edit,for:main.addItem(withTitle:"Edit",action:nil,keyEquivalent:""))
        NSApp.mainMenu=main
        let frame=NSScreen.main?.visibleFrame ?? NSMakeRect(0,0,1280,800)
        window=NSWindow(contentRect:NSMakeRect(0,0,min(1230,frame.width-48),min(800,frame.height-64)),styleMask:[.titled,.closable,.resizable,.miniaturizable,.fullSizeContentView],backing:.buffered,defer:false)
        window.title="Vocal Studio";window.titleVisibility = .hidden;window.titlebarAppearsTransparent=true
        window.backgroundColor=NSColor(calibratedRed:0.066,green:0.074,blue:0.095,alpha:1)
        window.minSize=NSSize(width:940,height:620);window.center()
        let cfg=WKWebViewConfiguration()
        cfg.userContentController.add(self,name:"studio")
        view=WKWebView(frame:.zero,configuration:cfg)
        view.navigationDelegate=self
        window.contentView=view
        let ui=Bundle.main.resourceURL!.appendingPathComponent("UI")
        view.loadFileURL(ui.appendingPathComponent("index.html"),allowingReadAccessTo:ui)
        window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
        do {
            try fm.createDirectory(at:root,withIntermediateDirectories:true)
            for u in folders() where fm.fileExists(atPath:u.appendingPathComponent("recording").path) {
                for n in ["Original","Studio"] {try? Wave.repair(u.appendingPathComponent(n+".wav"))}
                var data=readJSON(u.appendingPathComponent("take.json"));data["recovered"]=true
                try? writeJSON(data,u.appendingPathComponent("take.json"))
                try? fm.removeItem(at:u.appendingPathComponent("recording"))
            }
        }catch {fail(error)}
        Timer.scheduledTimer(withTimeInterval:2,repeats:true){[weak self] _ in
            guard let self=self else{return}
            self.scan()
            self.live.q.async {
                self.live.watch()
                if self.live.raw != nil,free()<150000000 {self.live.finish();self.fail(error("Low storage. Recording stopped to protect your take."))}
            }
        }
        Timer.scheduledTimer(withTimeInterval:0.18,repeats:true){[weak self] _ in
            guard let self=self,let p=self.player else {return}
            if self.playing && !p.isPlaying {self.playing=false}
            self.send("playback",["position":p.currentTime,"duration":p.duration,"playing":self.playing])
        }
    }
    func webView(_ webView:WKWebView,decidePolicyFor action:WKNavigationAction,decisionHandler:@escaping(WKNavigationActionPolicy)->Void){
        decisionHandler(action.request.url?.isFileURL==true && action.request.url?.lastPathComponent=="index.html" ? .allow:.cancel)
    }
    func webViewWebContentProcessDidTerminate(_ webView:WKWebView){ live.q.async{self.live.stop()};webView.reload() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{true}
    func applicationWillTerminate(_ notification:Notification){live.q.sync{live.stop()};stopPlay();speech?.cancel()}
    func send(_ name:String,_ obj:Json=[:]){
        DispatchQueue.main.async {
            if name=="live" {self.recording=obj["rec"] as? Bool ?? false;self.route=obj["route"] as? String ?? "Off"}
            self.view.callAsyncJavaScript("window.receive?.(kind,data)",arguments:["kind":name,"data":obj],in:nil,in:.page){_ in}
            if name=="saved" {self.list()}
        }
    }
    func fail(_ err:Error){send("error",["text":err.localizedDescription])}
    func scan(){
        let ds=devices().map{["name":$0.localizedName,"id":$0.uniqueID]}
        send("devices",["devices":ds,"free":free(),"auth":AVCaptureDevice.authorizationStatus(for:.audio).rawValue,"isolation":AVCaptureDevice.activeMicrophoneMode == .voiceIsolation,"ff":ffmpeg != nil])
    }
    func list(){
        let takeList:[Json]=folders().compactMap {u in
            if fm.fileExists(atPath:u.appendingPathComponent("recording").path){return nil}
            var data=readJSON(u.appendingPathComponent("take.json"))
            data["id"]=u.lastPathComponent;data["duration"]=length(u.appendingPathComponent("Original.wav"))
            return data
        }
        send("takes",["items":takeList])
    }
    func audio(_ body:@escaping(Live)throws->Void) {
        live.q.async { do{try body(self.live)} catch{self.live.state();self.fail(error)} }
    }
    func stopPlay(){
        player?.stop();player=nil;playing=false
        if let u=preview {try? fm.removeItem(at:u);preview=nil}
        send("playback",["playing":false,"position":0,"duration":0])
    }
    func play(_ u:URL,_ temporary:Bool=false,_ position:Double=0)throws{
        guard route=="Off",!recording else{throw error("Stop recording and routing before playback.")}
        stopPlay()
        if temporary {preview=u}
        let p=try AVAudioPlayer(contentsOf:u);p.currentTime=min(position,p.duration);player=p;playing=p.play()
        if !playing {throw error("Can’t play audio. Check your Mac output.")}
    }
    func pick(_ title:String)->URL? {
        let panel=NSOpenPanel();panel.title=title;panel.allowedContentTypes=[.audio];panel.canChooseDirectories=false
        return panel.runModal() == .OK ? panel.url:nil
    }
    func work(_ text:String,_ task:@escaping()throws->Void)throws{
        if job {throw error("A render is in progress.")}
        job=true;send("busy",["text":text])
        renderQ.async {
            do {try task()} catch {self.fail(error)}
            DispatchQueue.main.async {self.job=false;self.send("busy")}
        }
    }
    func transcribe(_ u:URL,_ locale:String) {
        speech?.cancel()
        SFSpeechRecognizer.requestAuthorization {auth in
            DispatchQueue.main.async {
                guard auth == .authorized,let r=SFSpeechRecognizer(locale:Locale(identifier:locale)),r.supportsOnDeviceRecognition else { self.fail(error("On-device speech recognition is unavailable. Check Speech Recognition permission and installed dictation languages."));return }
                let req=SFSpeechURLRecognitionRequest(url:u.appendingPathComponent("Studio.wav"))
                req.requiresOnDeviceRecognition=true;req.shouldReportPartialResults=true
                self.recognizer=r
                self.send("transcript",["text":"Listening to this take…"])
                self.speech=r.recognitionTask(with:req){result,err in
                    if let result {
                        let t=result.bestTranscription
                        let words=t.segments.filter{["um","uh","erm","umm","hmm","ah"].contains($0.substring.lowercased())}.map{String(format:"%@ %.2fs",$0.substring,$0.timestamp)}
                        let obj:Json=["text":t.formattedString,"fillers":words]
                        if result.isFinal {try? writeJSON(obj,u.appendingPathComponent("transcript.json"))}
                        if self.selected==u {self.send("transcript",obj)}
                    }else if let err {self.fail(err)}
                }
            }
        }
    }
    func userContentController(_ controller:WKUserContentController,didReceive message:WKScriptMessage) {
        guard message.frameInfo.isMainFrame,let d=message.body as? Json,let cmd=d["cmd"] as? String else{return}
        let arg=d["arg"] as? String ?? "",opts=d["opts"] as? Json ?? [:]
        do {
            switch cmd {
            case "init":send("prefs",readJSON(prefs));scan();list();audio{$0.state()}
            case "prefs":try writeJSON(opts,prefs)
            case "settings":audio{$0.strip.configure(opts as? [String:Double] ?? [:])}
            case "privacy":NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!)
            case "isolation":AVCaptureDevice.showSystemUserInterface(.microphoneModes)
            case "help":NSWorkspace.shared.open(URL(string:"https://existential.audio/blackhole/")!)
            case "connect":
                stopPlay()
                AVCaptureDevice.requestAccess(for:.audio){allowed in DispatchQueue.main.async {
                    self.scan()
                    guard allowed else {self.fail(error("Allow Vocal Studio in System Settings → Privacy & Security → Microphone."));return}
                    guard let dev=devices().first(where:{arg.isEmpty || $0.uniqueID==arg}) else{self.fail(error("No matching mic found. Reconnect the USB cable and select an input."));return}
                    self.audio{try $0.connect(dev)}
                }}
            case "off":audio{$0.stop()}
            case "calibrate":audio{l in
                guard l.last>0,l.raw==nil,l.route==nil else {throw error("Check your mic and turn off audio routing before calibration.")}
                l.cal=Calibration();l.state()
            }
            case "cancel":audio{$0.cal=nil;$0.state()}
            case "returnTest":audio{try $0.startCheck()}
            case "route":
                stopPlay()
                audio{l in
                    l.stopRoute()
                    if ["Virtual","Monitor","BlackHole"].contains(arg) {
                        guard l.last>0,l.cal==nil else{throw error("Check the microphone first.")}
                        l.route=try Route(arg)
                    }
                    l.state()
                }
            case "record":
                stopPlay()
                guard free()>250000000 else {throw error("Free up at least 250 MB before recording.")}
                audio{try $0.start(newTake(),opts)}
            case "pause":audio{if $0.raw != nil {$0.paused.toggle();$0.state()}}
            case "stop":audio{$0.finish()}
            case "folder":NSWorkspace.shared.open(root)
            case "refresh":scan();list()
            case "import":
                guard let u=pick("Import a recording") else{return}
                try work("Importing audio…") {
                    let f=newTake();try fm.createDirectory(at:f,withIntermediateDirectories:true)
                    let out=f.appendingPathComponent("Original.wav")
                    try runFF(["-i",u.path,"-vn","-ar","48000","-ac","1","-c:a","pcm_f32le","-fflags","+bitexact","-write_peak","off",out.path])
                    // Write a canonical 44-byte header for imported material, too.
                    let a=try AVAudioFile(forReading:out),tmp=f.appendingPathComponent("Converted.wav"),w=try Wave(tmp)
                    guard let buf=AVAudioPCMBuffer(pcmFormat:a.processingFormat,frameCapacity:48000) else {throw error("Cannot decode input.")}
                    while a.framePosition<a.length {
                        try a.read(into:buf);if buf.frameLength==0{break}
                        try w.append(Array(UnsafeBufferPointer(start:buf.floatChannelData![0],count:Int(buf.frameLength))))
                    }
                    try w.close();try fm.removeItem(at:out);try fm.moveItem(at:tmp,to:out)
                    try restyle(out,f.appendingPathComponent("Studio.wav"),opts["params"] as? [String:Double] ?? [:])
                    try writeJSON(["name":u.deletingPathExtension().lastPathComponent,"preset":arg,"imported":true],f.appendingPathComponent("take.json"))
                    self.list();self.send("saved",["id":f.lastPathComponent])
                }
            case "select":
                guard let u=folders().first(where:{$0.lastPathComponent==arg}) else{return}
                stopPlay();selected=u;tracks=[]
                send("selection",["id":arg,"wave":try waveform(u.appendingPathComponent("Original.wav")),"edit":readJSON(u.appendingPathComponent("edit.json")),"transcript":readJSON(u.appendingPathComponent("transcript.json"))])
            case "playpause":
                if let p=player {if p.isPlaying{p.pause();playing=false}else{playing=p.play()}}
            case "seek":player?.currentTime=d["seconds"] as? Double ?? 0
            case "silence":stopPlay()
            default:
                guard let f=selected else {return}
                switch cmd {
                case "reveal":NSWorkspace.shared.activateFileViewerSelecting([f])
                case "edit":try writeJSON(opts,f.appendingPathComponent("edit.json"))
                case "track":
                    if let u=pick("Choose a backing track"){tracks.append(u)}
                    send("tracks",["names":tracks.map{$0.lastPathComponent}])
                case "remove":
                    if let i=Int(arg),tracks.indices.contains(i){tracks.remove(at:i)}
                    send("tracks",["names":tracks.map{$0.lastPathComponent}])
                case "transcribe":transcribe(f,arg)
                case "direct":try play(f.appendingPathComponent(arg=="Original" ? "Original.wav":"Studio.wav"),false,player?.currentTime ?? 0)
                case "preview","export":
                    let beds=tracks,isPreview=cmd=="preview",position=player?.currentTime ?? 0
                    var target:URL?
                    let codec=opts["codec"] as? String ?? "wav",ext=codec=="float" ? "wav":codec
                    if !isPreview {
                        guard codecs.keys.contains(codec) else{return}
                        let panel=NSSavePanel();panel.nameFieldStringValue=String(f.lastPathComponent.dropLast(5))+" • Master."+ext
                        if let t=UTType(filenameExtension:ext){panel.allowedContentTypes=[t]}
                        guard panel.runModal() == .OK,let url=panel.url else{return}
                        guard !url.standardizedFileURL.path.hasPrefix(f.path+"/") else{throw error("Save a separate copy outside the original take folder.")};target=url
                    } else if route != "Off" || recording {throw error("Stop routing and recording before preview.")}
                    stopPlay()
                    try work(isPreview ? "Preparing preview…":"Exporting master…") {
                        let u=temp(isPreview ? "wav":ext)
                        var settings=opts;if isPreview {settings["codec"]="wav"}
                        do {
                            try render(f,settings,beds,u)
                            if let target {
                                if fm.fileExists(atPath:target.path){_=try fm.replaceItemAt(target,withItemAt:u)}else{try fm.moveItem(at:u,to:target)}
                                DispatchQueue.main.async {NSWorkspace.shared.activateFileViewerSelecting([target])}
                                self.send("notice",["text":"Export saved."])
                            }else{
                                DispatchQueue.main.async {
                                    guard self.selected==f else{try? fm.removeItem(at:u);return}
                                    do {try self.play(u,true,settings["compare"] as? Bool == true ? position:0)}catch{self.fail(error)}
                                }
                            }
                        }catch{try? fm.removeItem(at:u);throw error}
                    }
                default:break
                }
            }
        }catch{fail(error)}
    }
}
let app=NSApplication.shared
let delegate=Studio()
app.setActivationPolicy(.regular);app.delegate=delegate;app.run()
