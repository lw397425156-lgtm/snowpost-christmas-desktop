import AppKit
import AVFoundation

final class MusicBox {
    private(set) var player:AVAudioPlayer?
    let names=["铃儿响叮当","平安夜","祝你圣诞快乐","装饰大厅","圣诞树"]
    private let tracks=["bells","night","wish","deck","fir"]
    private(set) var selected=0
    private(set) var local:URL?
    var volume:Float = (UserDefaults.standard.object(forKey:"winter.musicVolume") as? NSNumber)?.floatValue ?? 0.24 {didSet{player?.volume=volume;UserDefaults.standard.set(volume,forKey:"winter.musicVolume")}}
    var playing:Bool{player?.isPlaying ?? false}
    func select(_ index:Int)throws{
        let url:URL?
        if index==names.count {url=local}
        else if tracks.indices.contains(index){url=Bundle.main.url(forResource:tracks[index],withExtension:"wav")}
        else{throw CocoaError(.fileNoSuchFile)}
        guard let u=url else{throw CocoaError(.fileNoSuchFile)}
        let next=try AVAudioPlayer(contentsOf:u);next.numberOfLoops = -1;next.volume=volume;next.prepareToPlay()
        let resume=playing;player?.stop();player=next;selected=index;if resume{next.play()}
    }
    func use(_ url:URL)throws{let old=local;local=url;do{try select(names.count)}catch{local=old;throw error}}
    func toggle()throws{if playing{player?.pause()}else{if player==nil{try select(selected)};guard player?.play()==true else{throw CocoaError(.fileReadUnknown)}}}
    func stop(){player?.stop();player?.currentTime=0}
}
