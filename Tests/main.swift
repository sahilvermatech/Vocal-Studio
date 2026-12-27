import Foundation
import AVFoundation
let dir=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try fm.createDirectory(at:dir,withIntermediateDirectories:true)
defer{try? fm.removeItem(at:dir)}
let u=dir.appendingPathComponent("Original.wav"),v=dir.appendingPathComponent("Studio.wav")
let a=try Wave(u)
var c=Calibration(),fx=Strip([:])
for j in 0..<1800 {
    let vol:Double=j<300 || j%150>115 ? 0.0002:0.25
    let x=(0..<480).map{Float(vol*sin(Double($0)*2*Double.pi/120))}
    c.add(x)
    if j<650 {try a.append(x)}
}
try a.close()
print("Calibration",try c.result())
try Wave.repair(u)
try restyle(u,v,[:])
let peaks=try waveform(u)
assert(peaks.max()!>0.5)
let y=fx.run([Float](repeating:5,count:48000))
assert(y.allSatisfy{$0.isFinite && abs($0)<=0.842})
print("Limiter passed, length",length(v))
for codec in codecs.keys {
    let o=dir.appendingPathComponent("test."+(codec=="float" ? "wav":codec))
    let options:Json=["segments":[[0.0,4.4],[5.2,6.4]],"source":"Current","codec":codec,"master":true,"fade":true,"short":true,"clean":true,"duck":true]
    try render(dir,options,[u,v],o)
    let file=try AVAudioFile(forReading:o)
    print(codec,file.length,file.fileFormat)
    assert(file.length>0)
}
try runFF(["-i",u.path,"-vn","-ar","48000","-ac","1","-c:a","pcm_f32le","-fflags","+bitexact","-write_peak","off",dir.appendingPathComponent("import.wav").path])
print("Import OK")
