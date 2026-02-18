import AVFoundation

@MainActor
final class PilotVoiceManager: NSObject {
    struct Transmission {
        let atcText: String
        let pilotReadback: String
        let onPilotReadbackStart: (() -> Void)?
    }

    private enum Phase {
        case idle
        case speakingATC
        case speakingPilot
    }

    private let synthesizer = AVSpeechSynthesizer()
    private var queue: [Transmission] = []
    private var currentTransmission: Transmission?
    private var phase: Phase = .idle

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func enqueueCommand(
        atcText: String,
        pilotReadback: String,
        onPilotReadbackStart: (() -> Void)? = nil
    ) {
        queue.append(
            Transmission(
                atcText: atcText,
                pilotReadback: pilotReadback,
                onPilotReadbackStart: onPilotReadbackStart
            )
        )
        processQueueIfNeeded()
    }

    private func processQueueIfNeeded() {
        guard phase == .idle else { return }
        guard !synthesizer.isSpeaking else { return }
        guard !queue.isEmpty else { return }

        currentTransmission = queue.removeFirst()
        guard let currentTransmission else { return }

        phase = .speakingATC
        playSquelchStart()
        synthesizer.speak(makeATCUtterance(text: currentTransmission.atcText))
    }

    private func speakPilotReadback() {
        guard let currentTransmission else {
            phase = .idle
            processQueueIfNeeded()
            return
        }
        phase = .speakingPilot
        currentTransmission.onPilotReadbackStart?()
        synthesizer.speak(makePilotUtterance(text: currentTransmission.pilotReadback))
    }

    private func completeCurrentTransmission() {
        playSquelchEnd()
        currentTransmission = nil
        phase = .idle
        processQueueIfNeeded()
    }

    private func makeATCUtterance(text: String) -> AVSpeechUtterance {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.45
        utterance.pitchMultiplier = 0.85
        return utterance
    }

    private func makePilotUtterance(text: String) -> AVSpeechUtterance {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-GB")
        utterance.rate = 0.48
        utterance.pitchMultiplier = 1.05
        return utterance
    }

    private func playSquelchStart() {
        // Placeholder for Piper radio "start squelch" audio.
    }

    private func playSquelchEnd() {
        // Placeholder for Piper radio "end squelch" static.
    }
}

extension PilotVoiceManager: @preconcurrency AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        switch phase {
        case .speakingATC:
            // Simulate pilot cognition delay before readback.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.speakPilotReadback()
            }
        case .speakingPilot:
            completeCurrentTransmission()
        case .idle:
            break
        }
    }
}
