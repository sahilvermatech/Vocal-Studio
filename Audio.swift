import Foundation
import AVFoundation
import Accelerate

typealias Json = [String:Any]
func error(_ text:String)->NSError { NSError(domain:"Vocal Studio",code:1,userInfo:[NSLocalizedDescriptionKey:text]) }
let rate = 48000.0
func db(_ amp:Double)->Double { 20*log10(max(amp,0.000001)) }
func amp(_ db:Double)->Double { pow(10,db/20) }
func clip(_ x:Double,_ lo:Double,_ hi:Double)->Double { max(lo,min(hi,x)) }

struct Filter {
    var b0=1.0,b1=0.0,b2=0.0,a1=0.0,a2=0.0,z1=0.0,z2=0.0
    mutating func set(_ kind:String, _ hz:Double,_ q:Double,_ gain:Double=0) {
        let w=2*Double.pi*hz/rate,c=cos(w),a=sin(w)/(2*q),v=amp(gain/2)
        var d=1+a
        a1 = -2*c; a2=1-a
        if kind=="hp" { b0=(1+c)/2;b1 = -1-c;b2=b0 }
        else if kind=="notch" { b0=1;b1=a1;b2=1 }
        else { d=1+a/v; b0=1+a*v;b1=a1;b2=1-a*v;a2=1-a/v }
        b0/=d;b1/=d;b2/=d;a1/=d;a2/=d
    }
    @inline(__always) mutating func tick(_ x:Double)->Double {
        let y=x*b0+z1;z1=b1*x-a1*y+z2;z2=b2*x-a2*y;return y
    }
}

// Stateful mono vocal strip. All time constants refer to the fixed 48 kHz stream.
final class Strip {
    var p=[String:Double]()
    var hp=Filter(),hum=Filter(),oct=Filter(),bass=Filter(),body=Filter(),presence=Filter(),air=Filter()
    var prev=0.0,prior=0.0,lp=0.0,low=0.0,env=0.0,hi=0.0,base=0.0,tail=0.0,reduce=1.0,comp=1.0,agc=1.0,lev=0.0,limit=1.0
    var step=0, gain=1.0, target=1.0
    init(_ settings:[String:Double]) { configure(settings) }
    func configure(_ settings:[String:Double]) {
        p=settings
        let hz=p["hum"] ?? 50
        hp.set("hp",p["hp"] ?? 75,0.707)
        hum.set("notch",max(50,hz),20);oct.set("notch",max(50,hz)*2,25)
        bass.set("peak",115,0.85,(p["depth"] ?? 30)*0.075-1.5)
        body.set("peak",275,1.2,((p["warmth"] ?? 40)-46)*0.085)
        presence.set("peak",3100,0.8,((p["clarity"] ?? 60)-32)*0.083)
        air.set("peak",10500,0.75,p["air"] ?? 1)
    }
    func run(_ input:[Float])->[Float] {
        var out=input
        let gate=p["gate"] ?? -49, noise=(p["noise"] ?? 45)/100, de=(p["smooth"] ?? 40)/100
        let room=(p["room"] ?? 35)/100,breath=(p["breath"] ?? 25)/100, plosive=(p["pop"] ?? 45)/100
        let ratio=p["ratio"] ?? 3, knee=p["threshold"] ?? -22, ceiling=amp(p["ceiling"] ?? -1.5)
        let level=(p["volume"] ?? 50)*0.16-4+(p["trim"] ?? 0)
        let sat=(p["drive"] ?? 15)*0.013, wet=1-(p["natural"] ?? 20)*0.008
        let auto=(p["auto"] ?? 1)>0, notch=(p["hum"] ?? 50)>0, clicks=(p["click"] ?? 1)>0
        let pre=amp(p["trim"] ?? 0),make=amp(level),attack=exp(-1/(48*(p["attack"] ?? 10))),release=exp(-1/(48*(p["release"] ?? 130)))
        let floor=amp(gate),norm=sat>0 ? 1/tanh(sat) : 1
        for i in input.indices {
            let next=input[i].isFinite ? Double(input[i]) : 0
            var x=prev
            if clicks && abs(x-prior)>0.08 && abs(next-prior)<abs(x-prior)*0.28 { x=(prior+next)*0.5 }
            prior=prev;prev=next
            var y=hp.tick(x)
            if notch {y=oct.tick(hum.tick(y))}
            low += 0.018*(y-low)
            y -= low*plosive*clip((abs(low)-0.11)*6,0,1)
            y=air.tick(presence.tick(body.tick(bass.tick(y))))
            lp += 0.52*(y-lp)
            let high=y-lp
            hi += 0.006*(abs(high)-hi);base += 0.006*(abs(y)-base)
            let hiss=clip((hi/(base+0.0002)-0.26)*2.8,0,1)
            y -= high*hiss*de*1.4
            env=max(abs(y),env*0.99935);tail=max(env,tail*0.99993)
            lev += 0.00004*(y*y-lev)
            if step%48==0 {
                let open=clip((env/floor-0.55)*0.58,0,1)
                let roomGain=1-room*0.85*clip((0.24-env/(tail+0.00001))*5,0,1)
                let breaths=1-breath*hiss*clip(1-env/0.05,0,1)
                target=(1-noise*(1-open))*roomGain*breaths
                let over=max(0,db(env*pre)-knee)
                gain=amp(-over*(1-1/ratio))
                if auto && env>floor*2 && lev>0.000001 {
                    agc += 0.001*(clip(0.09/(sqrt(lev)*pre),0.5,3.0)-agc)
                }
            }
            step &+= 1
            reduce += (target>reduce ? 0.015 : 0.00042)*(target-reduce)
            comp=gain+(comp-gain)*(gain<comp ? attack : release)
            y *= make*reduce*comp*(auto ? agc : 1)
            if sat>0 { y=tanh(sat*y)*norm }
            y=wet*y+(1-wet)*x*pre
            limit=min(limit+0.00022*(1-limit),ceiling/max(abs(y),0.000001))
            out[i]=Float(clip(y*limit,-ceiling,ceiling))
        }
        return out
    }
}

func stats(_ x:[Float])->(Double,Double) {
    var peak:Float=0,rms:Float=0
    if !x.isEmpty { vDSP_maxmgv(x,1,&peak,vDSP_Length(x.count));vDSP_rmsqv(x,1,&rms,vDSP_Length(x.count)) }
    return (db(Double(peak)),db(Double(rms)))
}
func spectrum(_ x:[Float])->[Double] {
    let n=min(x.count,1024)
    return [65,95,130,180,250,350,500,700,1000,1400,2000,2800,4000,5600,8000,11000,15000].map { f in
        let coeff=2*cos(2*Double.pi*Double(f)/rate)
        var a=0.0,b=0.0
        for s in x.suffix(n) {let t=Double(s)+coeff*a-b;b=a;a=t}
        return clip((db(sqrt(max(0,a*a+b*b-coeff*a*b))/Double(max(1,n)))+85)/65,0,1)
    }
}
struct Calibration {
    var frames=0,noise=[Double](),voice=[Double](),top = -120.0, brightness=0.0,levels=[Double]()
    mutating func add(_ x:[Float]) {
        let (peak,rms)=stats(x)
        if frames<144000 { noise.append(rms) }
        else {voice.append(rms);top=max(top,peak); if rms > -55 {brightness+=spectrum(x)[10]}}
        frames+=x.count;levels.append(rms)
    }
    func result() throws -> Json {
        let floor=noise.sorted()[noise.count/2],talk=voice.sorted()[voice.count*4/5]
        guard talk > -65,talk-floor>5 else { throw error("I couldn’t separate your voice from the room. Check mute, stay quiet first, then speak closer to the mic.") }
        var tails=[Double]()
        let hop=max(1,levels.count/90)
        for i in stride(from:hop,to:levels.count,by:hop) where levels[i-hop]>talk-3 && levels[i]<talk-10 { tails.append(levels[i]-levels[i-hop]) }
        let tail=tails.isEmpty ? -25 : tails.reduce(0,+)/Double(tails.count)
        let score=clip(55+(talk-floor-15)*1.35-abs(top+10)*1.2-(top > -0.5 ? 30:0),0,100)
        return ["noise":Int(floor),"voice":Int(talk),"peak":Int(top),"score":Int(score),"tail":Int(tail),"samples":tails.count,
            "settings":["trim":clip(-10-top,-12,14),"noise":clip(65+(floor+45)*1.4,18,96),"gate":clip(floor+10,-65,min(-28,talk-5)),"room":clip(62+tail,15,68),"clarity":clip(83-brightness/Double(max(1,voice.filter{$0 > -55}.count))*42,40,80)]]
    }
}

// Patch the two RIFF sizes once a second. A partial take remains recoverable
// even if the process is killed between updates.
final class Wave {
    let file:FileHandle
    var count=0
    init(_ url:URL)throws {
        guard FileManager.default.createFile(atPath:url.path,contents:nil) else {throw error("Can’t create a recording here.")}
        file=try FileHandle(forWritingTo:url)
        try header()
    }
    func header() throws {
        var d=Data()
        func word<T:FixedWidthInteger>(_ v:T){ var w=v.littleEndian;withUnsafeBytes(of:&w){d.append(contentsOf:$0)} }
        let bytes=UInt32(count*4)
        d.append(contentsOf:"RIFF".utf8);word(bytes+36);d.append(contentsOf:"WAVEfmt ".utf8)
        word(UInt32(16));word(UInt16(3));word(UInt16(1));word(UInt32(48000));word(UInt32(192000));word(UInt16(4));word(UInt16(32))
        d.append(contentsOf:"data".utf8);word(bytes)
        try file.seek(toOffset:0);try file.write(contentsOf:d);try file.seekToEnd()
    }
    func append(_ data:[Float]) throws {
        guard count+data.count<1073741800 else {throw error("WAV limit reached. Start a new take.")}
        let last=count/48000
        try data.withUnsafeBytes{ try file.write(contentsOf:Data($0)) }
        count+=data.count
        if count/48000 != last {try header()}
    }
    func close() throws {try header();try file.synchronize();try file.close()}
    static func repair(_ url:URL) throws {
        let h=try FileHandle(forUpdating:url);defer{try? h.close()}
        let size=try h.seekToEnd()
        guard size>=44,size<4294967296 else{return}
        for (pos,val) in [(4,UInt32(size-8)),(40,UInt32(size-44))] {
            try h.seek(toOffset:UInt64(pos));var v=val.littleEndian
            try withUnsafeBytes(of:&v){try h.write(contentsOf:Data($0))}
        }
    }
}
