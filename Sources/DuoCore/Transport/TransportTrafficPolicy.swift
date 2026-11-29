public enum TransportTrafficPolicy {
    public static let packetsPerSecond = 300
    public static let burstPackets = packetsPerSecond * 2
    public static let maximumFileChunksPerSecond = 125

    public static let fileChunkInterval = 1.0 / Double(min(maximumFileChunksPerSecond, packetsPerSecond / 2))
}
