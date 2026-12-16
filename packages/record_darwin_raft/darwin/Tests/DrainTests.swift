import AVFoundation
import XCTest
@testable import record_darwin

final class DrainTests: XCTestCase {
  func testStopDeliversConverterTail() throws {
    for rate in [44100.0, 48000.0] {
      let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: rate, channels: 1, interleaved: false)!
      let processor = try AudioStreamProcessor(config: makeConfig(encoder: "pcm16bits", sampleRate: 16000, numChannels: 1), srcFormat: format)
      var data = Data()
      let output = StreamOutput(processor: processor) { data.append($0) }
      // An unequal-rate final partial buffer leaves samples in the converter.
      let frames = Int(rate) + 111
      var offset = 0
      while offset < frames {
        let count = min(1024, frames - offset)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!
        buffer.frameLength = AVAudioFrameCount(count)
        for i in 0..<count { buffer.floatChannelData![0][i] = Float(0.5 * sin(2.0 * Double.pi * 440.0 * Double(offset + i) / rate)) }
        try output.write(buffer)
        offset += count
      }
      let before = data.count
      _ = output.close(delete: false)
      XCTAssertGreaterThan(data.count, before, "EOS must release delayed PCM at \(rate)")
      XCTAssertEqual(Double(data.count / 2), Double(frames) * 16000 / rate, accuracy: 2)
      _ = output.close(delete: false)
    }
  }
}

extension DrainTests {
  func testControllerDrainsQueuedAndStopProducedChunksBeforeReturning() throws {
    let h = ControllerHarness()
    try h.run {
      try h.controller.startStream(config: makeConfig(encoder: "pcm16bits"))
      h.platform.lastEngine!.raise(.chunk(Data([1, 2])))
      h.platform.lastEngine!.finishEvents = [.chunk(Data([3, 4]))]
      _ = h.controller.stop()
      XCTAssertEqual(h.sink.chunks, [Data([1, 2]), Data([3, 4])])
      XCTAssertEqual(h.sink.stops.count, 1)
    }
    h.drain()
    XCTAssertEqual(h.sink.chunks.count, 2)
  }

  func testCancelDiscardsQueuedChunks() throws {
    let h = ControllerHarness()
    try h.run {
      try h.controller.startStream(config: makeConfig(encoder: "pcm16bits"))
      h.platform.lastEngine!.raise(.chunk(Data([1, 2])))
      h.controller.cancel()
    }
    h.drain()
    XCTAssertTrue(h.sink.chunks.isEmpty)
  }
}
