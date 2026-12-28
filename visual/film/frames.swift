import AVFoundation
import CoreImage
// dec in.mp4 outdir : every frame as JPEG and the sound as WAV
let a = CommandLine.arguments, asset = AVURLAsset(url: URL(fileURLWithPath: a[1])), sem = DispatchSemaphore(value: 0)
Task {
  let v = try await asset.loadTracks(withMediaType: .video)[0]; let (sz, fps) = try await v.load(.naturalSize, .nominalFrameRate); let dur = try await asset.load(.duration)
  print("size", sz, "fps", fps, "seconds", dur.seconds)
  let r = try AVAssetReader(asset: asset); let o = AVAssetReaderTrackOutput(track: v, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]); r.add(o); r.startReading()
  let c = CIContext(); var n = 0; let cs = CGColorSpace(name: CGColorSpace.sRGB)!
  while let s = o.copyNextSampleBuffer() { autoreleasepool { if let p = CMSampleBufferGetImageBuffer(s) { try? c.writeJPEGRepresentation(of: CIImage(cvPixelBuffer: p), to: URL(fileURLWithPath: a[2] + String(format: "/%05d.jpg", n)), colorSpace: cs, options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.95]); n += 1 } } }
  print("frames", n)
  if let t = try await asset.loadTracks(withMediaType: .audio).first {
    let q = try AVAssetReader(asset: asset); let ao = AVAssetReaderTrackOutput(track: t, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 2, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false]); q.add(ao); q.startReading(); var d = Data()
    while let s = ao.copyNextSampleBuffer(), let b = CMSampleBufferGetDataBuffer(s) { let l = CMBlockBufferGetDataLength(b); var x = Data(count: l); x.withUnsafeMutableBytes { _ = CMBlockBufferCopyDataBytes(b, atOffset: 0, dataLength: l, destination: $0.baseAddress!) }; d.append(x) }
    try d.write(to: URL(fileURLWithPath: a[2] + "/sound.pcm")); print("sound", Double(d.count) / 176400)
  } else { print("no sound") }
  sem.signal()
}
sem.wait()
