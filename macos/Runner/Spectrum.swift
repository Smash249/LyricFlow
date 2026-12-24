import Accelerate
import Cocoa
import CoreAudio

// All analysis buffers belong to the serial audio callback queue.
final class SpectrumAnalyzer {
  private let setup = vDSP_create_fftsetup(11, FFTRadix(kFFTRadix2))!
  private var window = [Float](repeating: 0, count: 2048)
  private var real = [Float](repeating: 0, count: 2048)
  private var imag = [Float](repeating: 0, count: 2048)
  private var bands = [Double](repeating: 0, count: 48)
  private var cursor = 0
  private var sampleRate = 0.0
  private var edges = [Int](repeating: 0, count: 49)

  init() {
    vDSP_hann_window(&window, 2048, Int32(vDSP_HANN_NORM))
  }

  deinit { vDSP_destroy_fftsetup(setup) }

  func push(_ buffer: AudioBuffer, rate: Double, output: ([Double]) -> Void) {
    guard let data = buffer.mData else { return }
    if rate != sampleRate {
      sampleRate = rate
      for i in edges.indices {
        edges[i] = max(1, min(1023, Int(45 * pow(340, Double(i) / 48) * 2048 / rate)))
      }
    }
    let samples = data.assumingMemoryBound(to: Float.self)
    for i in stride(from: 0, to: Int(buffer.mDataByteSize) / 4,
                    by: max(1, Int(buffer.mNumberChannels))) {
      real[cursor] = samples[i] * window[cursor]
      imag[cursor] = 0
      cursor += 1
      if cursor == 2048 {
        cursor = 0
        real.withUnsafeMutableBufferPointer { r in
          imag.withUnsafeMutableBufferPointer { j in
            var split = DSPSplitComplex(realp: r.baseAddress!, imagp: j.baseAddress!)
            vDSP_fft_zip(setup, &split, 1, 11, FFTDirection(FFT_FORWARD))
          }
        }
        for b in bands.indices {
          let start = edges[b]
          var peak: Float = 0
          for k in start..<max(start + 1, edges[b + 1]) {
            peak = max(peak, real[k] * real[k] + imag[k] * imag[k])
          }
          let level = min(1, max(0, (10 * log10(Double(peak) + 1e-10) + 16) / 70))
          bands[b] = max(level, bands[b] * 0.81)
        }
        output(bands)
      }
    }
  }
}

final class Spectrum {
  private var tap = AudioObjectID(0)
  private var device = AudioObjectID(0)
  private var io: AudioDeviceIOProcID?
  private var sources: [AudioObjectID] = []
  private let queue = DispatchQueue(label: "dev.lyricflow.fft")
  private var generation = 0
  var onBands: (([Double]) -> Void)?
  var onStatus: ((String) -> Void)?

  private func musicSources(_ musicID: String) -> [AudioObjectID] {
    var property = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList,
      mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    let system = AudioObjectID(kAudioObjectSystemObject)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(system, &property, 0, nil, &size) == noErr,
          size > 0 else { return [] }
    var ids = [AudioObjectID](repeating: 0, count: Int(size) / 4)
    guard AudioObjectGetPropertyData(system, &property, 0, nil, &size, &ids) == noErr
      else { return [] }
    property.mSelector = kAudioProcessPropertyPID
    let apps = NSRunningApplication.runningApplications(withBundleIdentifier: musicID)
    return ids.filter { id in
      var pid: pid_t = 0
      var length = UInt32(MemoryLayout<pid_t>.size)
      guard AudioObjectGetPropertyData(id, &property, 0, nil, &length, &pid) == noErr else {
        return false
      }
      var buffer = [CChar](repeating: 0, count: 4096)
      guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return false }
      let path = String(cString: buffer)
      return apps.contains { app in
        guard let root = app.bundleURL?.path else { return false }
        return path.hasPrefix(root + "/")
      }
    }.sorted()
  }

  var player: MusicPlayer? {
    didSet {
      guard player != oldValue else { return }
      stop()
      onBands?([])
    }
  }

  func refresh() {
    guard let player else {
      onStatus?("等待播放器输出音频")
      return
    }
    let ids = musicSources(player.rawValue)
    if ids.isEmpty {
      if !sources.isEmpty { stop() }
      onStatus?("等待\(player.name)输出音频")
      return
    }
    guard sources != ids else { return }
    stop()
    sources = ids
    let current = generation
    let desc = CATapDescription(stereoMixdownOfProcesses: ids)
    desc.name = "LyricFlow"
    desc.isPrivate = true
    desc.muteBehavior = .unmuted
    func check(_ status: OSStatus) throws {
      if status != noErr { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
    }
    do {
      try check(AudioHardwareCreateProcessTap(desc, &tap))
      var format = AudioStreamBasicDescription()
      var size = UInt32(MemoryLayout.size(ofValue: format))
      var property = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat,
        mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
      try check(AudioObjectGetPropertyData(tap, &property, 0, nil, &size, &format))
      let rate = format.mSampleRate
      guard rate > 0, format.mBitsPerChannel == 32,
            format.mFormatFlags & kAudioFormatFlagIsFloat != 0 else {
        throw NSError(domain: "LyricFlow.Format", code: -1)
      }
      let config: [String: Any] = [
        kAudioAggregateDeviceNameKey: "LyricFlow",
        kAudioAggregateDeviceUIDKey: UUID().uuidString,
        kAudioAggregateDeviceIsPrivateKey: true,
        kAudioAggregateDeviceTapAutoStartKey: true,
        kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: desc.uuid.uuidString,
                                         kAudioSubTapDriftCompensationKey: true]]
      ]
      try check(AudioHardwareCreateAggregateDevice(config as CFDictionary, &device))
      let analyzer = SpectrumAnalyzer()
      try check(AudioDeviceCreateIOProcIDWithBlock(&io, device, queue) {
        [weak self] _, input, _, _, _ in
        guard input.pointee.mNumberBuffers > 0 else { return }
        analyzer.push(input.pointee.mBuffers, rate: rate, output: { values in
          DispatchQueue.main.async {
            guard self?.generation == current else { return }
            self?.onBands?(values)
          }
        })
      })
      try check(AudioDeviceStart(device, io))
      onStatus?("已接入\(player.name)音频")
    } catch {
      stop()
      sources = ids // Don't keep requesting permission on a timer after a denial.
      onStatus?("音频不可用 (\((error as NSError).code))，检查权限后重新开启")
    }
  }

  func stop() {
    generation += 1
    if let io {
      AudioDeviceStop(device, io)
      AudioDeviceDestroyIOProcID(device, io)
    }
    io = nil
    if device != 0 { AudioHardwareDestroyAggregateDevice(device) }
    if tap != 0 { AudioHardwareDestroyProcessTap(tap) }
    device = 0
    tap = 0
    sources = []
  }

  deinit { stop() }
}
