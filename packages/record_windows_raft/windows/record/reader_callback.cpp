#include "record/reader_callback.h"

#include <shlwapi.h>
#include <algorithm>

namespace record_windows
{
	ReaderCallback::ReaderCallback(std::shared_ptr<RecorderDispatcher> dispatcher, Handler handler)
		: m_nRefCount(1),
		m_dispatcher(std::move(dispatcher)),
		m_handler(std::move(handler))
	{
	}

	void ReaderCallback::Disarm()
	{
		m_handler = nullptr;
	}

    std::shared_ptr<ReaderCallback::PendingSample> ReaderCallback::WaitSample()
    {
        std::unique_lock<std::mutex> lock(m_pendingMutex);
        auto ready = [this] {
            while (!m_pending.empty() && m_pending.front()->consumed.load()) m_pending.pop_front();
            return !m_pending.empty();
        };
        if (!m_pendingReady.wait_for(lock, std::chrono::seconds(5), ready)) return nullptr;
        auto sample = m_pending.front();
        m_pending.pop_front();
        return sample;
    }

    void ReaderCallback::Deliver(const std::shared_ptr<PendingSample>& sample)
    {
        if (sample->consumed.exchange(true)) return;
        {
            std::lock_guard<std::mutex> lock(m_pendingMutex);
            auto it = std::find(m_pending.begin(), m_pending.end(), sample);
            if (it != m_pending.end()) m_pending.erase(it);
        }
        auto handler = m_handler;
        if (handler) handler(sample->hr, sample->stream, sample->timestamp, sample->sample.Get());
        sample->sample.Reset();
    }

    STDMETHODIMP ReaderCallback::OnReadSample(HRESULT hrStatus, DWORD dwStreamIndex, DWORD flags, LONGLONG timestamp, IMFSample* sample)
    {
        auto pending = std::make_shared<PendingSample>();
        pending->hr = hrStatus;
        pending->stream = dwStreamIndex;
        pending->flags = flags;
        pending->timestamp = timestamp;
        pending->sample = sample;
        {
            std::lock_guard<std::mutex> lock(m_pendingMutex);
            while (!m_pending.empty() && m_pending.front()->consumed.load()) m_pending.pop_front();
            m_pending.push_back(pending);
        }
        m_pendingReady.notify_one();
        AddRef();
        if (!m_dispatcher->Post([this, pending] { Deliver(pending); Release(); })) {
            {
                std::lock_guard<std::mutex> lock(m_pendingMutex);
                auto it = std::find(m_pending.begin(), m_pending.end(), pending);
                if (it != m_pending.end()) m_pending.erase(it);
                pending->consumed = true;
                pending->sample.Reset();
            }
            Release();
        }
        return S_OK;
    }

	STDMETHODIMP ReaderCallback::QueryInterface(REFIID iid, void** ppv)
	{
		static const QITAB qit[] =
		{
			QITABENT(ReaderCallback, IMFSourceReaderCallback),
			{ 0 },
		};
		return QISearch(this, qit, iid, ppv);
	}

	STDMETHODIMP_(ULONG) ReaderCallback::AddRef()
	{
		return InterlockedIncrement(&m_nRefCount);
	}

	STDMETHODIMP_(ULONG) ReaderCallback::Release()
	{
		ULONG uCount = InterlockedDecrement(&m_nRefCount);
		if (uCount == 0)
		{
			delete this;
		}
		return uCount;
	}
}
