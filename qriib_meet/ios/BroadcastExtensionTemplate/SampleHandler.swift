// Based on the meeting-tool Broadcast Extension transport by Alex-Dan Bumbu.
// SocketConnection / SampleUploader retain their original copyright notices.
import ReplayKit
import Combine
import OSLog

let broadcastLogger = OSLog(subsystem: "qriib.wiisaal.broadcast", category: "Broadcast")

final class SampleHandler: RPBroadcastSampleHandler {
    private var connection: SocketConnection?
    private var uploader: SampleUploader?
    private var timer: DispatchSourceTimer?
    private var stopRequest: AnyCancellable?

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "RTCAppGroupIdentifier") as? String,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
              let socket = SocketConnection(filePath: container.appendingPathComponent("rtc_SSFD").path) else {
            finishBroadcastWithError(NSError(domain: "QriibBroadcast", code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Screen sharing is not configured for this application."]))
            return
        }
        connection = socket
        uploader = SampleUploader(connection: socket)
        socket.didClose = { [weak self] error in
            self?.stop(error)
        }
        stopRequest = DarwinNotificationCenter.shared.publisher(for: .broadcastRequestStop)
            .sink { [weak self] _ in self?.stop(nil) }
        DarwinNotificationCenter.shared.postNotification(.broadcastStarted)
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "qriib.broadcast.connect"))
        self.timer = timer
        timer.schedule(deadline: .now(), repeating: .milliseconds(100))
        timer.setEventHandler { [weak self] in
            guard let self = self else { return }
            if self.connection?.open() == true {
                self.timer?.cancel()
                self.timer = nil
            }
        }
        timer.resume()
    }

    private func stop(_ error: Error?) {
        cleanup()
        finishBroadcastWithError(error ?? NSError(domain: RPRecordingErrorDomain, code: 10001,
            userInfo: [NSLocalizedDescriptionKey: "Screen sharing stopped"]))
    }
    private func cleanup() {
        timer?.cancel()
        timer = nil
        stopRequest?.cancel()
        stopRequest = nil
        connection?.didClose = nil
        connection?.close()
        connection = nil
        uploader = nil
        DarwinNotificationCenter.shared.postNotification(.broadcastStopped)
    }
    override func broadcastFinished() { cleanup() }
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        if sampleBufferType == .video { uploader?.send(sample: sampleBuffer) }
    }
}
