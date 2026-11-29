public enum AudioStreamFormat {
    public static let maximumCookieBytes = 4096
    public static let bitRate = 128_000
    public static let sampleRate = 48_000.0
    public static let channelCount: UInt32 = 2
    public static let framesPerPacket: UInt32 = 1024
}

public enum AudioCodecError: Error, Equatable {
    case invalidFormat, invalidPacket
}
