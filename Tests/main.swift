import CoreGraphics
import Foundation
for cols in 1...8 {
    for rows in 1...6 {
        let frames = (0..<cols*rows).map { i in CGRect(x:(i%cols-2)*800,y:(i/cols-1)*600,width:800,height:600) }
        for i in frames.indices {
            let expected: [Int?] = [i%cols==0 ? nil:i-1,i%cols==cols-1 ? nil:i+1,i<cols ? nil:i-cols,i+cols>=frames.count ? nil:i+cols]
            for d in 0..<4 { precondition(Layout.next(i,d,frames)==expected[d]) }
            precondition(Layout.source(frames[i],frames)==i)
        }
    }
}
let a = CGRect(x:0,y:0,width:1000,height:800), b = CGRect(x:-700,y:30,width:700,height:500)
precondition(Layout.place(a,from:a,to:b)==b)
precondition(Layout.source(CGRect(x:-100,y:100,width:400,height:200),[a,b])==0)
print("48 grids, placement and spanning tests passed")

precondition(Layout.requestedArrow == [4,0,6,2])
for y in [-800,800] {
    let other = CGRect(x:0,y:y,width:1000,height:800)
    let frames = [a,Layout.flip(other,top:800)]
    let direction = y > 0 ? 2 : 3
    precondition(Layout.next(0,direction,frames) == 1)
    precondition(Layout.next(1,direction,frames) == nil)
    let about = CGRect(x:300,y:250,width:400,height:300)
    let placed = Layout.place(Layout.flip(about,top:800),from:a,to:frames[1])
    precondition(Layout.flip(placed,top:800) == about.offsetBy(dx:0,dy:CGFloat(y)))
}
print("Boundary arrow and AppKit coordinate tests passed")
