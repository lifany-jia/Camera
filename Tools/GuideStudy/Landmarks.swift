import Foundation
import Vision
import CoreImage
let output = URL(fileURLWithPath: CommandLine.arguments[1])
for p in CommandLine.arguments.dropFirst(2) {
 let stem = URL(fileURLWithPath: p).deletingPathExtension().lastPathComponent
 let h=VNImageRequestHandler(url:URL(fileURLWithPath:p))
 let hands=VNDetectHumanHandPoseRequest()
 hands.maximumHandCount=8
 let face=VNDetectFaceLandmarksRequest()
 let objects=VNGenerateForegroundInstanceMaskRequest()
 let person = VNGeneratePersonSegmentationRequest()
 person.qualityLevel = .accurate
 try h.perform([hands,face,objects,person])
 guard let instance = objects.results?.first, let personBuffer = person.results?.first?.pixelBuffer,
       let source = CIImage(contentsOf: URL(fileURLWithPath:p), options:[.applyOrientationProperty:true]) else {
     print("无法提取前景：",stem); continue
 }
 let foreground = try instance.generateScaledMaskForImage(forInstances: instance.allInstances, from: h)
 for (label, buffer) in [("foreground",foreground),("person",personBuffer)] {
     try CIContext().writePNGRepresentation(of: CIImage(cvPixelBuffer:buffer), to:output.appendingPathComponent(stem + "-" + label + ".png"), format:.L8, colorSpace:CGColorSpaceCreateDeviceGray())
 }
 let results=try (hands.results ?? []).map { obs in
   try obs.recognizedPoints(.all).compactMapValues { p in p.confidence > 0.18 ? [p.x,1-p.y,Double(p.confidence)] : nil }.reduce(into:[String:[Double]]()){ $0[$1.key.rawValue.rawValue]=$1.value }
 }
 let faces=(face.results ?? []).compactMap{ f -> [String:Any]? in
   guard let l=f.landmarks else{return nil}
   func pts(_ r: VNFaceLandmarkRegion2D?)->[[Double]]{(r?.normalizedPoints ?? []).map{[f.boundingBox.minX+$0.x*f.boundingBox.width,1-f.boundingBox.minY-$0.y*f.boundingBox.height]}}
   return ["jaw":pts(l.faceContour),"left":pts(l.leftEye),"right":pts(l.rightEye),"nose":pts(l.noseCrest),"roll":f.roll ?? 0,
           "median":pts(l.medianLine),"noseOut":pts(l.nose),"lips":pts(l.outerLips),"lbrow":pts(l.leftEyebrow),"rbrow":pts(l.rightEyebrow),"yaw":f.yaw ?? 0]
 }
 // Leave space around close crops so Vision can locate flexed arms.
 let factor = min(600/source.extent.width,640/source.extent.height)
 let dx = (800-source.extent.width*factor)/2
 let dy = 960-80-source.extent.height*factor
 let padded = source.transformed(by:CGAffineTransform(scaleX:factor,y:factor))
     .transformed(by:CGAffineTransform(translationX:dx,y:dy))
     .composited(over:CIImage(color:.gray)).cropped(to:CGRect(x:0,y:0,width:800,height:960))
 let body = VNDetectHumanBodyPoseRequest()
 try VNImageRequestHandler(ciImage:padded).perform([body])
 var arms = [[[Double]]]()
 for observation in body.results ?? [] {
     let points = try observation.recognizedPoints(.all)
     let sides:[[VNHumanBodyPoseObservation.JointName]] = [[.leftShoulder,.leftElbow,.leftWrist],[.rightShoulder,.rightElbow,.rightWrist]]
     for side in sides {
         for (a,b) in zip(side,side.dropFirst()) {
             guard let first=points[a],let last=points[b],min(first.confidence,last.confidence)>0.2 else { continue }
             arms.append([first,last].map { point in
                 [(point.x*800-dx)/(source.extent.width*factor),((1-point.y)*960-80)/(source.extent.height*factor)]
             })
         }
     }
 }
 let data=try JSONSerialization.data(withJSONObject:["hands":results,"faces":faces,"arms":arms])
 try data.write(to:output.appendingPathComponent(stem + ".json"))
 print(stem,results.map{$0.count},objects.results?.first?.allInstances.count ?? 0)
}
