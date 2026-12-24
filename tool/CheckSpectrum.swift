import CoreAudio
import Foundation

@main
struct CheckSpectrum {
  static func analyze(_ hz: Double) -> [Double] {
    let analyzer = SpectrumAnalyzer()
    var input = [Float](repeating: 0, count: 4096)
    for i in 0..<2048 {
      input[2 * i] = Float(sin(Double(i) * hz * 2 * .pi / 48000)) * 0.15
    }
    var result = [Double]()
    input.withUnsafeMutableBytes {
      let buffer = AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32($0.count),
                               mData: $0.baseAddress)
      analyzer.push(buffer, rate: 48000) { result = $0 }
    }
    return result
  }

  static func main() {
    let silence = analyze(0)
    precondition(silence.count == 48 && silence.allSatisfy { $0 == 0 })
    for hz in [187.5, 1500, 6000] {
      let bands = analyze(hz)
      let peak = bands.firstIndex(of: bands.max()!)!
      let expected = log(hz / 45) / log(340) * 48
      precondition(abs(Double(peak) - expected) < 2)
      print("\(hz) Hz: band \(peak) / 48")
    }
  }
}
