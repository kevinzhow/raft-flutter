#include "record/record.h"
#include "test/fake_capture_engine.h"
#include "test/recorder_test_support.h"
#include <gtest/gtest.h>

namespace record_windows {
class TailEngine : public FakeCaptureEngine {
 public:
  explicit TailEngine(ICaptureEngine::SampleHandler handler) : handler(std::move(handler)) {}
  // No override keyword: this same regression builds against pre-drain upstream.
  HRESULT Drain() {
    Microsoft::WRL::ComPtr<IMFSample> sample;
    Microsoft::WRL::ComPtr<IMFMediaBuffer> buffer;
    HRESULT hr = MFCreateSample(&sample);
    if (SUCCEEDED(hr)) hr = MFCreateMemoryBuffer(160, &buffer);
    if (SUCCEEDED(hr)) hr = buffer->SetCurrentLength(160);
    if (SUCCEEDED(hr)) hr = sample->AddBuffer(buffer.Get());
    if (SUCCEEDED(hr)) hr = sample->SetSampleDuration(50000);
    if (SUCCEEDED(hr)) handler(S_OK, 0, 0, sample.Get());
    return hr;
  }
 private:
  ICaptureEngine::SampleHandler handler;
};
TEST(DrainTest, DeliversPendingTailBeforeDecidingTakeIsEmpty) {
  auto dispatcher = std::make_shared<RecorderDispatcher>();
  size_t bytes = 0; bool stopped = false; bool late = false;
  RecorderCallbacks callbacks;
  callbacks.onChunk = [&](std::vector<uint8_t> chunk) { bytes += chunk.size(); late |= stopped; };
  callbacks.onStopped = [&](const RecordStop&) { stopped = true; };
  Recorder recorder(dispatcher, callbacks, [](auto, auto handler) { return std::make_unique<TailEngine>(std::move(handler)); });
  auto hr = Call(*dispatcher, [&] {
    auto config = MakeConfig(AudioEncoder::pcm16bits, AudioRouteChange::pause);
    config->sampleRate = 16000;
    auto started = recorder.StartStream(std::move(config));
    return SUCCEEDED(started) ? recorder.Stop().hr : started;
  });
  EXPECT_HRESULT_SUCCEEDED(hr);
  EXPECT_EQ(bytes, 160u);
  EXPECT_TRUE(stopped);
  EXPECT_FALSE(late);
  Call(*dispatcher, [&] { return recorder.Dispose(); });
}
}

namespace record_windows {
TEST(DrainTest, ConsumesPostedSampleExactlyOnceBeforeDisarm) {
  auto dispatcher = std::make_shared<RecorderDispatcher>();
  int delivered = 0;
  ReaderCallback* callback = nullptr;
  Call(*dispatcher, [&] {
    callback = new ReaderCallback(dispatcher, [&](HRESULT, DWORD, LONGLONG, IMFSample*) { ++delivered; });
    Microsoft::WRL::ComPtr<IMFSample> sample;
    EXPECT_HRESULT_SUCCEEDED(MFCreateSample(&sample));
    // The dispatcher task is still running: ordinary delivery is queued behind it.
    callback->OnReadSample(S_OK, 0, 0, 123, sample.Get());
    auto pending = callback->WaitSample();
    EXPECT_NE(pending, nullptr);
    if (pending) callback->Deliver(pending);
    EXPECT_EQ(delivered, 1);
    callback->Disarm();
    return 0;
  });
  Call(*dispatcher, [&] { EXPECT_EQ(delivered, 1); callback->Release(); return 0; });
}
}
