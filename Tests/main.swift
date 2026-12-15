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
