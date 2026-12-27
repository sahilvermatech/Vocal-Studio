import Foundation
import AVFoundation

let fm=FileManager.default
let ffmpeg=["/opt/homebrew/bin/ffmpeg","/usr/local/bin/ffmpeg"].first{fm.isExecutableFile(atPath:$0)}
func temp(_ ext:String="wav")->URL { fm.temporaryDirectory.appendingPathComponent(UUID().uuidString+"."+ext) }
func runFF(_ args:[String])throws {
    guard let ffmpeg else{throw error("This action requires FFmpeg. Install it with Homebrew and relaunch Vocal Studio.")}
    let job=Process(),log=Pipe()
    job.executableURL=URL(fileURLWithPath:ffmpeg)
    job.arguments=["-hide_banner","-loglevel","error","-nostdin","-y"]+args
    job.standardError=log
    try job.run()
    let data=log.fileHandleForReading.readDataToEndOfFile()
    job.waitUntilExit()
    if job.terminationStatus != 0 {throw error(String((String(data:data,encoding:.utf8) ?? "Render failed.").prefix(360)))}
}
func length(_ u:URL)->Double {
    guard let h=try? fm.attributesOfItem(atPath:u.path)[.size] as? NSNumber else{return 0}
    return max(0,h.doubleValue-44)/192000
}
func waveform(_ u:URL) throws -> [Double] {
    let h=try FileHandle(forReadingFrom:u);defer{try? h.close()}
    var values=[Double]()
    let stride=max(1,Int(length(u)*rate)/450)
    for i in 0..<450 {
        try h.seek(toOffset:UInt64(44+i*stride*4))
        let d=try h.read(upToCount:min(stride,4096)*4) ?? Data()
        let peak=d.withUnsafeBytes{ $0.bindMemory(to:Float.self).reduce(Float(0)){ max($0,abs($1)) }}
        values.append(clip((db(Double(peak))+65)/65,0,1))
    }
    return values
}
func restyle(_ original:URL,_ output:URL,_ params:[String:Double])throws{
    let file=try FileHandle(forReadingFrom:original);defer{try? file.close()}
    try file.seek(toOffset:44)
    let w=try Wave(output),fx=Strip(params)
    while let data=try file.read(upToCount:192000), !data.isEmpty {
        let v=data.withUnsafeBytes{Array($0.bindMemory(to:Float.self))}
        try w.append(fx.run(v))
    }
    try w.close()
}
let codecs=["wav":["-c:a","pcm_s24le"],"float":["-c:a","pcm_f32le"],"mp3":["-c:a","libmp3lame","-b:a","320k"],"flac":["-c:a","flac","-sample_fmt","s32"],"m4a":["-c:a","aac","-b:a","256k"]]
func render(_ folder:URL,_ e:Json,_ tracks:[URL],_ dest:URL)throws {
    let original=folder.appendingPathComponent("Original.wav"),source=e["source"] as? String ?? "Studio"
    let scratch=temp();defer{try? fm.removeItem(at:scratch)}
    var input=source=="Original" ? original : folder.appendingPathComponent("Studio.wav")
    if source=="Current" { try restyle(original,scratch,e["params"] as? [String:Double] ?? [:]);input=scratch }
    var args=["-i",input.path]
    var parts=[String]()
    let duration=length(input)
    let segments=(e["segments"] as? [[Double]] ?? [[0,duration]]).filter{$0.count==2 && $0[1]-$0[0]>0.01 && $0[0]>=0 && $0[1]<=duration+0.02}
    guard !segments.isEmpty else{throw error("Select a longer part of your recording.")}
    if segments.count>1 {parts.append("[0:a]asplit=\(segments.count)"+segments.indices.map{"[p\($0)]"}.joined())}
    for (i,s) in segments.enumerated() {
        let label=segments.count>1 ? "[p\(i)]":"[0:a]"
        parts.append(label+"atrim=start=\(s[0]):end=\(s[1]),asetpts=PTS-STARTPTS[c\(i)]")
    }
    var chain=segments.indices.map{"[c\($0)]"}.joined()+"concat=n=\(segments.count):v=0:a=1"
    func yes(_ s:String)->Bool {e[s] as? Bool == true}
    if yes("clean"){ chain+=",adeclick,afftdn=nr=12:nf=-45:tn=1" }
    if yes("short"){chain+=",silenceremove=start_periods=1:start_duration=0.025:start_threshold=-48dB:start_silence=0.12:stop_periods=-1:stop_duration=0.65:stop_threshold=-48dB:stop_silence=0.28:timestamp=write"}
    if yes("fade"){chain+=",afade=t=in:d=0.08,areverse,afade=t=in:d=0.22,areverse"}
    chain+="[speech]";parts.append(chain)
    var last="speech"
    let gains=e["gains"] as? [Double] ?? [],offsets=e["offsets"] as? [Double] ?? []
    for (i,u) in tracks.enumerated() {
        args += ["-i",u.path]
        let gain=i<gains.count ? clip(gains[i],-60,6) : -20
        let offset=i<offsets.count ? Int(clip(offsets[i],0,86400)*1000):0
        parts.append("[\(i+1):a]aresample=48000,aformat=channel_layouts=mono,volume=\(gain)dB,adelay=\(offset):all=1,apad[m\(i)]")
        var bed="m\(i)"
        if yes("duck") {
            parts.append("[\(last)]asplit=2[v\(i)][k\(i)]")
            parts.append("[m\(i)][k\(i)]sidechaincompress=threshold=0.025:ratio=8:attack=15:release=400[d\(i)]")
            last="v\(i)";bed="d\(i)"
        }
        parts.append("[\(last)][\(bed)]amix=inputs=2:duration=first:normalize=0[mix\(i)]");last="mix\(i)"
    }
    let lufs=clip(e["lufs"] as? Double ?? -16,-24,-12)
    let master=yes("master") ? "loudnorm=I=\(lufs):TP=-1.5:LRA=8,aresample=48000" : "anull"
    parts.append("[\(last)]"+master+",alimiter=limit=0.89125:level=false:latency=1[out]")
    args+=["-filter_complex",parts.joined(separator:";"),"-map","[out]","-ar","48000","-ac","1"]
    let codec=e["codec"] as? String ?? "wav"
    try runFF(args+(codecs[codec] ?? codecs["wav"]!)+[dest.path])
    guard let output=try? AVAudioFile(forReading:dest),output.length>0 else{throw error("The result is empty. Turn off pause removal or try a wider selection.")}
}
