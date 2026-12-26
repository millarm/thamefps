import Foundation
import simd

/// The shops of Buttermarket. Plans and heights come from the town model.
/// Fronts follow the photographs listed in the README. A comment says which
/// ones are inferred because no photograph shows them clearly.
enum Buttermarket {
    static let clay=0x854d3d, dark=0x704739, slate=0x4e5056, white=0xeee9df, cream=0xe6dcc6
    static let ink=0x232326, joinery=0xeeeae0, brick=0x964f3a, red=0xa65440, flint=0x8b8579

    static func draw(_ b:Building,_ w:World)->Bool {
        switch b.id {
        // North-east side, from the Town Hall end.
        case 1038739046:gables(w,b.id)
        case 1038739047:wrapped(w,b.id)
        case 1038739088:sage(w,b.id)
        case 1038908924:narrow(w,b.id)
        case 1038739087:awninged(w,b.id)
        case 1038739086:barber(w,b.id)
        case 1038739097:saracen(w,b.id)
        case 1038739091:threeStorey(w,b.id)
        case 1038739089:brooks(w,b.id)
        case 1038739090:domino(w,b.id)
        case 1038739092:cornfield(w,b.id)
        case 950078079:flintCorner(w,b.id)
        // South-west side, from the North Street end.
        case 950078070:timbered(w,b.id)
        case 950078077:blackGoo(w,b.id)
        case 950078078:brothers(w,b.id)
        case 1038905336:pumpCorner(w,b.id)
        case 1038905334:cheese(w,b.id)
        case 1038905333:butcher(w,b.id)
        case 1038905330:georgian(w,b.id)
        case 1038905337:whiteBlock(w,b.id)
        default:return false
        }
        return true
    }

    // No. 1: twin roughcast gables over a red fascia.
    static func gables(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(35.9,2.8),P(44.2,8.6),side:P(9.6,-20)), w=s.w, h=w/2, wood=0x4a3226, crimson=0xa31d2c
        s.walls(4.95,8,cream,open:2.45);s.rear(8,cream,dark)
        s.roof(4.95,7.1,8,dark,cream)
        for i in 0..<2 {
            let l=Double(i)*h
            s.gable(l+0.05,l+h-0.05,5.0,8.35,6.5,dark,cream,boards:cream,z:0.1,over:0.12)
            s.band(l+0.05,l+h-0.05,4.86,0.15,0x2e2a28,out:0.16)
            s.casement(l+h*0.5,1.35,3.45,4.65,2,1,2,wood,sill:wood)
            s.pane(s.f,s.world.residential.register(s.f,6.4,"street-kit/attic"),l+h*0.5,0.85,6.15,6.85,1,1,joinery,0.12)
        }
        for x in [0.08,h,w-0.08] {s.pipe(x,x==h ? 3.35:0,4.9)}
        s.f.rod(s.f.pos(h,0.1,3.35),s.f.pos(0.1,0.1,3.2),0.04,ink)
        s.fascia(0.05,w-0.05,2.5,3.1,crimson,"Clintons",0xffffff,font:"SnellRoundhand",size:0.75,cornice:crimson)
        s.door(0.75,0.85,2.4,0xf0ede4,glazed:0.55,light:false)
        s.display(1.3,3.5,0.55,2.45,2,joinery,.property,riser:cream,transom:1.95)
        s.lobby(3.5,5.7,1.0,0.55,2.45,joinery,0x35383c,.property,riser:cream)
        s.display(5.7,w-0.12,0.55,2.45,4,joinery,.property,riser:cream,transom:1.95)
        s.f.sign("BUTTERMARKET",0.9,0.09,0.03,3.35,0x1c1c1c,1.0)
        s.done()
    }
    // No. 2: white render, sashes, a dark window and a recessed entrance.
    static func wrapped(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(44.2,8.6),P(51.2,13.5),side:P(7.4,-13.2)), w=s.w, pale=0xf2e9d7, grey=0x4a5059, blue=0x9cc6d6
        s.walls(5.75,7.5,0xf4f3ee,open:-0.7);s.rear(7.5,white,dark)
        s.roof(5.75,8.1,7.5,dark,0xf4f3ee);_=pale
        s.f.box(w/2,0.14,w,0.3,5.45,5.72,0xf6f5f1);s.f.box(w/2,0.08,w,0.18,5.3,5.45,0xf6f5f1)
        for x in [w*0.42,w*0.8] {s.window(x,1.0,3.55,5.05,3,4)}
        s.plinth(0.42,0x5b6066)
        s.window(w*0.4,1.75,0.95,2.6,1,1,0x33363b,z:0.03,display:.property)
        s.f.box(w*0.79,0.0,2.7,0.06,-0.6,3.05,grey)
        s.fascia(w*0.79-1.25,w*0.79+1.25,2.45,3.0,blue,"All Wrapped Up",0x1f3440,font:"SnellRoundhand",cornice:grey)
        s.door(w*0.79-0.72,0.9,2.38,grey,grey,glazed:0.5,light:false,z:0.03)
        s.display(w*0.79-0.2,w*0.79+1.25,0.4,2.4,2,grey,.property,z:0.03)
        for x in [w*0.17,w*0.56] {s.f.circle(x,0.02,1.35,0.17,blue)}
        s.hanging(w-0.25,3.75,1.25,0.95,blue,["All Wrapped","Up"],0x1f3440,reach:0.35,font:"SnellRoundhand")
        // The vine trained over the entrance.
        var vine=[(Double,Double,Double)]()
        for i in 0..<34 {let t=Double(i)/33;vine.append((w*0.36+t*w*0.62,0.12,3.15+0.42*sin(t*2.6)+0.14*sin(t*19)))}
        for (p,q) in zip(vine,vine.dropFirst()) {s.f.rod(s.f.pos(p.0,p.1,p.2),s.f.pos(q.0,q.1,q.2),0.024,0x5a4634,6)}
        s.f.rod(s.f.pos(w-0.12,0.12,0),s.f.pos(w-0.12,0.12,3.5),0.04,0x5a4634,6)
        s.leaves(vine.filter{Int($0.0*10)%3 != 0},0.16,9,[0x63793b,0x7d8d45,0x8a9a50,0x566b34])
        s.chimney(w-0.5,2.6,7.0,8.75,2)
        s.pipe(w-0.05,0,5.4,0xe9e7e1)
        s.aboard(w*0.79+0.9,1.0,0x20242a,["All Wrapped","Up"])
        s.done()
    }
    // No. 3: cream render above a sage green shopfront.
    static func sage(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(51.2,13.5),P(56.2,17.0),side:P(7.4,-13.2)), w=s.w, sage=0xa9bfae, green=0x5b7052
        s.walls(4.85,6.5,cream,open:2.55);s.rear(6.5,cream,dark)
        s.roof(4.85,6.7,6.5,dark,cream)
        for x in [w*0.27,w*0.74] {s.window(x,1.15,3.4,4.65,2,2,green,sill:green)}
        s.fascia(0,w,2.55,3.05,sage,cornice:sage)
        s.f.sign("SANDWICHES   ·   JACKET POTATOES",w*0.8,0.15,0.17,2.8,0x2e4034,w/2,font:.init(name:"Georgia",size:18))
        s.display(0.12,w*0.62,0.75,2.55,2,sage,.restaurant,riser:0x2b2c2b,transom:2.05)
        s.door(w*0.72,0.9,2.5,sage,sage,glazed:0.7)
        s.display(w*0.84,w-0.1,0.75,2.55,1,sage,.restaurant,riser:0x2b2c2b,transom:2.05)
        for x in [0.06,w-0.06] {s.pilaster(x,0.16,2.55,sage)}
        s.trough(0.4,w*0.58,0.78,0.22,0x6f7f6c)
        s.aboard(0.9,0.75,0x1d1f1e,["SANDWICHES","HOT DRINKS","SALADS"]);s.aboard(w-0.7,0.8,0x1d1f1e,["TODAY","SOUP","PANINI"],height:0.8)
        s.done()
    }
    // No. 4: inferred. A narrow painted house with a small bowed shop window.
    static func narrow(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(56.2,17.0),P(58.8,18.8),side:P(7.4,-13)), w=s.w, blue=0x34506b
        s.walls(5.2,6,0xeadfc8,open:2.5);s.rear(6,cream,dark)
        s.roof(5.2,6.9,6,clay,cream)
        s.window(w/2,1.0,3.35,4.75,3,4)
        s.fascia(0,w,2.5,2.95,blue,cornice:joinery)
        s.display(0.1,w*0.6,0.7,2.5,1,joinery,.chocolate,riser:blue,bars:(4,4))
        s.door(w*0.8,0.8,2.45,blue,glazed:0.9)
        s.done()
    }
    // No. 5: the red awning seen along the street. Other details are inferred.
    static func awninged(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(58.8,18.8),P(64.6,22.9),side:P(9,-18)), w=s.w
        s.walls(4.4,6.5,white,open:2.6);s.rear(6.5,white,clay)
        s.roof(4.4,6.6,6.5,clay,white)
        for x in [w*0.25,w*0.73] {s.dormer(x,1.35,0.25,3.55,4.75,white,clay,3,3,rise:0.75)}
        s.fascia(0,w,2.6,3.1,0xf0ece2,cornice:joinery)
        s.display(0.15,w*0.4,0.6,2.55,2,joinery,.clothes,riser:white,transom:2.1)
        s.lobby(w*0.4,w*0.62,0.9,0.6,2.55,joinery,0x7a1f25,.clothes,riser:white)
        s.display(w*0.62,w-0.15,0.6,2.55,2,joinery,.clothes,riser:white,transom:2.1)
        s.awning(0.1,w-0.1,2.75,1.15,0.55,0xb3212b)
        s.plinth(0.3,0x303235);s.chimney(w-0.6,3.2,5.8,7.6,3)
        s.done()
    }
    // No. 6: low white front with a small-paned shop window and side passage.
    static func barber(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(64.6,22.9),P(70.3,26.9),side:P(5,-9)), w=s.w
        s.walls(5.35,7.2,white,open:2.55);s.rear(7.2,white,clay)
        s.roof(5.35,7.9,7.2,clay,white)
        for x in [w*0.18,w*0.5,w*0.8] {s.window(x,0.95,3.55,4.95,3,4)}
        // A tiled pentice runs over the shop.
        s.face([s.f.pos(0,0,3.2),s.f.pos(w,0,3.2),s.f.pos(w,0.55,2.78),s.f.pos(0,0.55,2.78)],clay,V(0,1,0))
        s.f.box(w/2,0.52,w,0.06,2.66,2.79,ink);s.f.box(w/2,0.28,w,0.5,2.52,2.66,joinery)
        s.display(0.1,w*0.52,0.65,2.52,3,joinery,.salon,riser:0x2e3236,bars:(3,4))
        s.door(w*0.62,0.85,2.45,0x2a2d31,glazed:0.7,light:false)
        s.display(w*0.7,w*0.86,0.65,2.52,1,joinery,.salon,riser:0x2e3236,bars:(3,4))
        s.f.panel(w*0.93,0.02,0.85,-0.4,2.3,0x141416);s.f.box(w*0.93,0.03,1.0,0.12,2.3,2.42,0x3a3029)
        s.pipe(w-0.08,0,5.3)
        s.done()
    }
    // No. 7: the former Saracen's Head. Lime render over rubble, gable to the street.
    static func saracen(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(70.3,26.9),P(76.0,30.8),side:P(8.4,-11.9)), w=s.w, lime=0xe7e8c4, stone=0xb6a993, blue=0x24356f
        s.walls(4.75,8,lime,side:lime,open:2.3);s.rear(8,lime,clay)
        s.f.panel(w/2,-0.02,w,-0.7,2.4,stone)
        s.gable(0,w,4.75,8.75,8.5,clay,lime,z:0.08)
        s.face([s.f.pos(0,0.08,2.28),s.f.pos(w,0.08,2.28),s.f.pos(w,0.08,4.75),s.f.pos(0,0.08,4.75)],lime,s.out)
        s.casement(w*0.47,2.9,3.55,4.95,3,3,4,z:0.12,sill:ink)
        // A little tiled roof on carved brackets shelters the upper window.
        s.face([s.f.pos(w*0.47-1.75,0.08,5.65),s.f.pos(w*0.47+1.75,0.08,5.65),s.f.pos(w*0.47+1.75,0.72,5.12),s.f.pos(w*0.47-1.75,0.72,5.12)],0x774736,V(0,1,0))
        s.f.box(w*0.47,0.42,3.4,0.6,5.04,5.1,0x4b3d30)
        for x in [w*0.47-1.6,w*0.47+1.6] {s.f.rod(s.f.pos(x,0.1,4.55),s.f.pos(x,0.62,5.06),0.07,joinery,6);s.f.box(x,0.13,0.14,0.12,4.35,5.05,joinery)}
        s.fascia(w*0.08,w*0.97,2.5,3.2,blue,"7 BUTTERMARKET",0xcdb06a,size:0.5,cornice:0x202021)
        s.casement(w*0.37,2.75,0.85,2.2,3,3,4,sill:0x2a2a2a)
        s.door(w*0.84,0.95,2.3,joinery,glazed:0.95,light:false,step:0.22)
        s.f.panel(w*0.57,0.01,0.95,-0.1,0.4,0xd5d2c6)
        s.hanging(w*0.3,3.35,0.95,1.35,0x86c2cf,["SARACEN’S","HEAD","","7 BUTTERMARKET"],0x16202b,reach:0.45,border:0x3e6a70,scroll:false)
        s.f.panel(w*0.93,0.02,0.24,1.2,1.65,0x17171a)
        s.done()
    }
    // No. 8: three storeys of flint and red brick over a painted shopfront.
    static func threeStorey(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(76.0,30.8),P(81.1,34.4),side:P(5.2,-7.4)), w=s.w, shop=0xd9d7cd
        s.walls(6.95,7.2,flint,side:0xb3a998,open:2.7);s.rear(7.2,brick,slate)
        s.roof(6.95,8.7,7.2,clay,0xb3a998)
        s.quoins(0,2.9,6.9,red,1);s.quoins(w,2.9,6.9,red,-1)
        for y in [4.9,6.68] {s.band(0,w,y,0.2,red)}
        for x in [w*0.27,w*0.73] {
            s.window(x,1.0,3.35,4.65,2,2,head:.brick,trim:red);s.window(x,0.95,5.4,6.45,2,2,head:.brick,trim:red)
            for k in [-1.0,1] {s.quoins(x+k*0.53,3.3,4.7,red,k);s.quoins(x+k*0.5,5.35,6.5,red,k)}
        }
        s.fascia(0,w,2.65,3.15,shop,cornice:shop)
        for x in [0.16,w*0.56,w-0.16] {s.pilaster(x,0.3,2.65,shop)}
        s.display(0.32,w*0.53,0.6,2.65,2,shop,.fabrics,riser:shop,transom:2.15)
        s.door(w*0.77,1.0,2.5,shop,shop,glazed:0.8)
        s.chimney(0.5,3.5,7.8,9.6,2,width:1.2)
        s.done()
    }
    // No. 9: pale green lined render and arched shop lights.
    static func brooks(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(81.1,34.4),P(84.8,37.0),side:P(2.7,-3.8)), w=s.w, sea=0xa9c4b4, pale=0xdfe5dc
        s.walls(4.7,5.5,sea,open:2.65);s.rear(5.5,sea,clay)
        s.roof(4.7,6.75,5.5,clay,sea)
        for x in [w*0.23,w*0.76] {s.window(x,1.0,3.2,4.5,2,2,head:.trim,trim:joinery,sill:0x232326)}
        s.fascia(0,w,2.6,3.0,pale,"Mary Brooks",0x2b3330,font:"SnellRoundhand",size:0.75,cornice:pale)
        for i in 0..<3 {
            let x0=0.12+Double(i)*(w*0.72-0.12)/3, x1=x0+(w*0.72-0.12)/3, c=(x0+x1)/2, r=(x1-x0)/2
            s.display(x0,x1,0.62,2.55,1,pale,.clothes,riser:pale)
            for k in [-1.0,1] {s.face([s.f.pos(c+k*r,0.06,2.56),s.f.pos(c+k*r,0.06,2.16),s.f.pos(c+k*r*0.72,0.06,2.4),s.f.pos(c+k*r*0.3,0.06,2.52)],pale,s.out)}
        }
        s.door(w*0.86,0.82,2.5,pale,pale,glazed:1.15,step:0.14)
        s.plinth(0.18,0x26282a);s.pipe(w*0.74,0,2.6);s.pipe(w-0.05,0,4.6)
        s.done()
    }
    // No. 10: white brick, red awning and two canted shop windows.
    static func domino(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(84.8,37.0),P(89.9,40.6),side:P(5.9,-8.4)), w=s.w, crimson=0xa92331
        s.walls(4.6,6.5,white,open:2.7);s.rear(6.5,white,clay)
        s.roof(4.6,6.8,6.5,0x774736,white)
        for x in [w*0.3,w*0.72] {s.casement(x,1.2,3.3,4.4,2,2,3)}
        s.f.box(w*0.51,0.02,0.95,0.05,3.5,4.15,0x1f1f21);s.f.panel(w*0.51,0.05,0.9,3.53,4.12,0xefeeea)
        s.f.sign("Solicitors",0.62,0.14,0.056,3.85,0x303236,w*0.51)
        let e=w*0.86
        s.fascia(0,e,2.72,3.05,crimson,"MENSWEAR    FORMAL WEAR",0xffffff,font:"HelveticaNeue",size:0.5,cornice:joinery,lead:true)
        s.display(0.1,e*0.37,0.75,2.65,2,joinery,.clothes,riser:white)
        s.lobby(e*0.37,e*0.63,0.65,0.75,2.65,joinery,joinery,.clothes,splay:0.28,riser:white)
        s.display(e*0.63,e-0.05,0.75,2.65,2,joinery,.clothes,riser:white)
        s.f.box(e/2,0.1,0.95,0.06,2.35,2.62,0x7d1f2a);s.f.sign("DOMINO",0.75,0.14,0.14,2.49,0xffffff,e/2)
        for x in [e*0.19,e*0.8] {s.f.sign("DOMINO",0.95,0.2,0.09,1.0,0xf3f3f0,x,font:.init(name:"HelveticaNeue",size:18))}
        s.awning(0.05,e,2.7,0.5,0.12,crimson,valance:0.24)
        s.f.panel(w*0.93,-0.5,0.95,-0.4,2.7,0xe4e0d6);s.door(w*0.93,0.75,2.2,0x1f2023,light:false,z:-0.48)
        s.f.panel(w*0.93,0.02,0.95,2.4,2.75,0xeeece6)
        s.done()
    }
    // No. 11: the bakery, standing forward of its neighbour.
    static func cornfield(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(89.1,41.8),P(92.5,44.3),side:P(4.7,-7.5)), w=s.w, stucco=0xdccfae, ivory=0xefe8cf, brown=0x6d3a25
        s.walls(4.9,6,red,side:white,open:2.75);s.rear(6,red,clay)
        s.roof(4.9,7.4,6,0x774736,white,left:0.9,right:0)
        s.chequer(0,w,3.15,4.85,0x77716b)
        s.window(w*0.52,1.15,3.4,4.65,3,2,sill:joinery)
        s.f.box(w/2,0.1,w,0.12,2.98,3.42,ivory);s.f.sign("Cornfield   Bakery & Café",w*0.9,0.26,0.17,3.2,0x2f2a26,w/2)
        s.f.box(w/2,0.12,w,0.16,2.72,2.96,0x23221f);s.f.sign("SANDWICHES · TEA ROOM · TAKE-AWAY",w*0.86,0.1,0.21,2.84,0xe9e2c8,w/2)
        s.display(0.05,w*0.42,0.95,2.7,1,joinery,.restaurant,riser:stucco,bars:(2,2))
        s.door(w*0.56,0.85,2.55,0x8a5a33,glazed:0.85,light:false,step:0.2)
        s.display(w*0.71,w-0.05,0.95,2.7,1,joinery,.restaurant,riser:stucco,bars:(2,2))
        s.hanging(w*0.3,3.25,0.9,0.75,0x5a2e1f,["Cornfield","Bakery","& Café"],0xe9d9a8)
        let shared=s.base
        s.done()
        // The white return towards Domino has a window of its own.
        let r=Shell(world,id,P(89.9,40.6),P(89.1,41.8))
        r.m.offset=shared
        r.f.box(r.w/2,0.1,r.w,0.12,2.72,3.0,ivory);r.f.sign("Cornfield",r.w*0.8,0.18,0.17,2.86,0x2f2a26,r.w/2,font:.init(name:"SnellRoundhand",size:18))
        r.display(0.15,r.w-0.05,0.95,2.7,1,joinery,.restaurant,riser:stucco,bars:(2,2))
        r.window(r.w*0.5,0.7,3.45,4.55,1,2)
        r.done()
    }
    // No. 12: flint with red brick dressings, on the corner of North Street.
    static func flintCorner(_ world:World,_ id:Int) {
        let a=P(92.5,44.3), c=P(97.4,47.8), d=P(102.2,39.8), shop=0xe9e8e4, deep=8.6
        let s=Shell(world,id,a,c,side:P(4.6,-7.6)), w=s.w
        let eave=7.35, peak=11.4
        s.walls(eave,deep,flint,side:flint,open:3.0)
        s.gable(0,w,eave,peak,deep,dark,flint,boards:0xf4f2ec,fancy:true,over:0.45)
        s.quoins(0,3.3,eave,red,1);s.quoins(w,3.3,eave,red,-1)
        for y in [5.55,7.3] {s.band(0.0,w,y,0.2,red)}
        s.bay(w*0.5,2.7,0.62,3.75,5.15,0xf2f0ea,3,2,cap:0x6d7276,skirt:0.25)
        s.casement(w*0.5,1.75,6.15,7.15,3,1,2);s.band(w*0.5-1.05,w*0.5+1.05,7.2,0.22,red,out:0.03)
        for k in [-1.0,1] {s.quoins(w*0.5+k*0.9,6.05,7.2,red,k);s.quoins(w*0.5+k*1.4,3.6,5.5,red,k)}
        s.window(w*0.5,0.55,8.75,9.4,2,2,head:.brick,trim:red)
        // Iron cresting stands on the lead above the shop.
        for i in 0...26 {let x=0.25+Double(i)*(w-0.5)/26;s.f.rod(s.f.pos(x,0.42,3.72),s.f.pos(x,0.42,4.0),0.012,ink,5)}
        s.f.rod(s.f.pos(0.2,0.42,4.0),s.f.pos(w-0.2,0.42,4.0),0.018,ink)
        s.fascia(0,w,3.0,3.55,shop,"Pretty Like Pictures",0x2d3b3a,size:0.55,cornice:shop,z:0.05,lead:true)
        for x in [0.2,w-0.2] {s.pilaster(x,0.36,3.0,shop,z:0.05)}
        s.display(0.4,w*0.7,0.55,3.0,2,shop,.fabrics,riser:brick,transom:2.45)
        s.door(w*0.83,0.95,2.9,shop,shop,glazed:0.7)
        let datum=s.base
        s.chimney(w*0.5,6.8,9.8,13.2,4,width:1.7)
        s.done()
        // North Street side.
        let r=Shell(world,id,c,d), v=r.w
        r.m.offset=datum
        r.quoins(0,3.6,eave,red,1);r.quoins(v,0,eave,red,-1)
        for y in [3.35,5.55,7.1] {r.band(0,v,y,0.2,red)}
        r.casement(1.9,2.0,3.85,5.15,3,1,2)
        for i in 0..<9 {
            let t=Double(i)/8*2-1
            r.f.box(1.9+t*1.05,0.01,0.2,0.04,5.2+0.16*(1-t*t),5.45+0.16*(1-t*t),i%2==0 ? red:0xb36343)
        }
        r.window(5.6,1.05,3.85,5.15,2,2,head:.brick,trim:red);r.window(7.9,0.95,3.85,5.15,2,2,head:.brick,trim:red)
        r.window(5.6,1.05,0.9,2.45,2,2,head:.brick,trim:red);r.door(7.8,0.95,2.5,0x2c4a45)
        r.fascia(0,2.7,3.0,3.55,shop,"PICTURE FRAMING",0x2d3b3a,size:0.4,cornice:shop,z:0.05,lead:true)
        for x in [0.2,2.5] {r.pilaster(x,0.36,3.0,shop,z:0.05)}
        r.display(0.4,2.3,0.55,3.0,1,shop,.fabrics,riser:brick,transom:2.45)
        r.plinth(0.35,brick);r.pipe(3.0,0,7.2)
        r.done()
    }

    // Nos 12a and 13: the former Oxford Arms, now a restaurant.
    static func timbered(_ world:World,_ id:Int) {
        let oak=0x27231f, plaster=0xeedbc0, deep=7.8, eave=5.15
        let s=Shell(world,id,P(92.1,79.2),P(100.5,62.9)), w=s.w, f=s.f
        s.walls(eave,deep,plaster,open:-0.7)
        s.roof(eave,8.0,deep,clay,plaster,right:0.0)
        s.plinth(0.4,0x232324)
        s.band(0,w,2.75,0.32,oak,out:0.12);s.band(0,w,eave-0.12,0.16,oak,out:0.08);s.band(0,w,3.75,0.09,oak)
        s.studs(0,w,3.05,eave-0.1,oak)
        for x in stride(from:0.0,through:w,by:w/6) {f.box(x,0.03,0.2,0.08,0.4,2.8,oak)}
        let small=(w*0.27,1.95), large=(w*0.74,3.1)
        for (c,h) in [small,large] {
            let top=h>2 ? 9.1:7.9, z=0.16
            s.gable(c-h,c+h,eave,top,6.4,clay,plaster,boards:oak,z:z,over:0.16)
            s.face([f.pos(c-h,z,3.0),f.pos(c+h,z,3.0),f.pos(c+h,z,eave),f.pos(c-h,z,eave)],plaster,s.out)
            func top2(_ x:Double)->Double {top-(abs(x-c)/h)*(top-eave)-0.18}
            s.studs(c-h+0.08,c+h-0.08,3.0,top,oak,0.56,z:z*2+0.06,within:top2)
            for y in [3.0,eave-0.05] {f.box(c,z+0.02,h*2,0.08,y,y+0.17,oak)}
            for k in [-1.0,1] {s.board(P(c+k*(h-0.1),eave+0.1),P(c+k*h*0.45,eave-1.5),z+0.05,0.14,0.05,oak)}
        }
        // Leaded casements, upstairs and down.
        for (x,span,parts) in [(1.5,1.3,2),(small.0,2.0,3),(w*0.47,2.9,4),(large.0-0.2,2.7,4)] {
            let z=x==small.0 || x>w*0.6 ? 0.2:0.05
            f.panel(x,z-0.002,span+0.1,3.55,4.95,oak)
            s.casement(x,span,3.65,4.85,parts,3,4,oak,z:z,sill:oak)
        }
        for (x,span,parts) in [(1.9,2.0,3),(w*0.47,2.6,4),(w*0.70,2.5,4),(w*0.90,1.5,2)] {
            f.panel(x,0.02,span+0.16,0.85,2.6,oak);s.casement(x,span,0.95,2.5,parts,3,5,oak,z:0.045,sill:oak)
        }
        let door=w*0.31
        f.panel(door,0.03,1.35,-0.4,2.5,oak);f.panel(door,0.04,1.0,0,2.15,0x141312)
        for i in 0..<12 {let a=Double(i)*Double.pi/12,b=a+Double.pi/12;f.m.tri(f.pos(door,0.045,2.1),f.pos(door+0.5*cos(a),0.045,2.1+0.3*sin(a)),f.pos(door+0.5*cos(b),0.045,2.1+0.3*sin(b)),0x141312)}
        s.fascia(door-1.5,door+1.5,2.66,3.05,0x1d1c1c,"PREZZO",0xe9e4d6,size:0.7,z:0.06)
        f.box(w*0.62,0.05,1.1,0.05,1.35,1.9,0x1b1b1c)
        s.chimney(w*0.04+0.4,3.9,7.2,9.7,3,width:1.0);s.chimney(w*0.545,3.4,7.0,10.2,4,width:1.35);s.chimney(w*0.97,4.8,7.2,9.4,4,width:1.6)
        s.pipe(w*0.445,0,5.1,oak)
        s.hanging(w-0.6,3.3,0.8,1.0,0x1d1c1c,["PREZZO"],0xe9e4d6)
        s.rear(deep,plaster,clay)
        let datum=s.base
        s.done()
        // The end that looks up North Street.
        let r=Shell(world,id,P(100.5,62.9),P(92.8,58.9)), v=r.w
        r.m.offset=datum
        r.plinth(0.4,0x232324)
        for (y,h) in [(2.75,0.32),(eave-0.12,0.18),(3.75,0.09)] {r.band(0,v,y,h,oak,out:0.09)}
        func rake(_ x:Double)->Double {eave+(1-abs(x-deep/2)/(deep/2))*2.7}
        r.studs(0,min(v,deep),3.05,8,oak,within:rake)
        r.studs(0,v,0.4,2.8,oak,1.5)
        r.f.panel(1.9,0.055,2.1,3.55,4.95,oak);r.casement(1.9,2.0,3.65,4.85,3,3,4,oak,z:0.07,sill:oak)
        r.f.panel(5.4,0.055,2.1,3.55,4.95,oak);r.casement(5.4,2.0,3.65,4.85,3,3,4,oak,z:0.07,sill:oak)
        r.door(0.95,1.05,2.45,oak,oak,light:false,z:0.03)
        r.f.panel(3.4,0.05,2.2,0.85,2.6,oak);r.casement(3.4,2.1,0.95,2.5,3,3,5,oak,z:0.06,sill:oak)
        r.fascia(1.8,5.0,2.66,3.05,0x1d1c1c,"PREZZO",0xe9e4d6,size:0.7,z:0.06)
        r.f.panel(6.5,0.05,1.6,0.85,2.6,oak);r.casement(6.5,1.5,0.95,2.5,2,3,5,oak,z:0.06,sill:oak)
        r.done()
    }
    // No. 14: cream render, black joinery and two ornamented gables.
    static func blackGoo(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(94.4,56.5),P(85.3,49.6)), w=s.w, black=0x26272a, wood=0x5a2a20, wall=0xeedbc0
        s.walls(5.05,8,wall,open:2.75);s.rear(8,wall,clay)
        s.roof(5.05,7.6,8,clay,wall)
        s.window(1.45,1.35,3.45,4.85,1,2,black,z:0.03,display:.home)
        for (c,h,t) in [(w*0.43,2.15,8.6),(w*0.82,1.85,8.0)] {
            s.gable(c-h,c+h,4.9,t,7,clay,wall,boards:black,fancy:true,z:0.06,over:0.3)
            s.bay(c,1.75,0.5,3.65,5.0,black,2,2,cap:clay,skirt:0.42,capRise:0.42)
            s.window(c,0.62,6.15,7.2,1,2,black,z:0.08)
        }
        s.pipe(w*0.63,3.3,4.9);s.pipe(0.1,0,5.0)
        s.fascia(0.05,w-0.05,2.75,3.3,0x1c1c1d,"BLACK GOO",0xefe6cf,font:"AvenirNext-Bold",cornice:black,at:w*0.35)
        s.f.sign("CAFÉ & TAP ROOM",2.6,0.2,0.17,3.02,0xefe6cf,w*0.8,font:.init(name:"AvenirNext-Bold",size:18))
        s.display(0.15,w*0.3,0.55,2.7,2,wood,.restaurant,riser:brick,transom:2.3)
        s.display(w*0.3,w*0.6,0.55,2.7,2,wood,.restaurant,riser:brick,transom:2.3)
        s.lobby(w*0.6,w*0.8,1.0,0.55,2.7,wood,wood,.restaurant,riser:brick)
        s.display(w*0.8,w-0.15,0.55,2.7,1,wood,.restaurant,riser:brick,transom:2.3)
        s.chimney(w*0.64,4,7.0,9.4,2,width:1.1)
        s.aboard(w*0.55,0.95,0x1c1c1d,["COFFEE","CAKES","CRAFT BEER"])
        s.done()
    }
    // No. 15: tall black and white gable.
    static func brothers(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(85.3,49.6),P(81.1,46.4)), w=s.w, oak=0x24211f, c=w/2, plaster=0xeedbc0
        s.walls(6.2,8,plaster,open:2.65);s.rear(8,brick,clay)
        s.gable(0,w,6.2,9.35,8.4,clay,plaster,boards:oak,fancy:true,z:0.05,over:0.32)
        for y in [3.15,5.35,6.1] {s.band(0,w,y,0.17,oak,out:0.12)}
        s.studs(0.08,w-0.08,3.3,6.2,oak,0.58,z:0.09)
        s.studs(0.4,w-0.4,6.2,9,oak,0.58,z:0.15){x in 9.35-abs(x-c)/c*3.15-0.25}
        s.bay(c,2.1,0.55,3.75,5.0,oak,4,4,cap:clay,skirt:0.4)
        s.f.panel(c,0.075,1.5,6.35,7.6,oak);s.casement(c,1.35,6.5,7.5,2,3,4,oak,z:0.09,sill:oak)
        s.f.rod(s.f.pos(c,0,9.3),s.f.pos(c,0,10.5),0.02,ink);s.f.rod(s.f.pos(c-0.35,0,10.2),s.f.pos(c+0.35,0,10.2),0.014,ink);s.f.panel(c+0.2,0,0.32,10.25,10.4,ink)
        s.fascia(0,w,2.65,3.15,0x1d1d1f,"brothers",0xe8e1d0,font:"AvenirNext-Bold",cornice:0x1d1d1f)
        s.display(0.12,w*0.58,0.6,2.6,2,0x1d1d1f,.salon,riser:0x1d1d1f)
        s.door(w*0.79,0.95,2.5,0x1d1d1f,0x1d1d1f,glazed:0.6)
        s.done()
    }
    // No. 17, listed: lined render under a steep half-hipped roof, beside Pump Lane.
    static func pumpCorner(_ world:World,_ id:Int) {
        let a=P(80.1,43.8), b=P(74.9,39.7), s=Shell(world,id,a,b), w=s.w, wall=0xe9e0c8, grey=0x7d8580
        s.walls(4.75,7,wall,open:2.6);s.rear(7,wall,clay)
        s.roof(4.75,8.1,7,dark,wall,left:0.45)
        for x in [w*0.18,w*0.5,w*0.82] {s.window(x,0.95,3.3,4.55,2,2,head:.plain)}
        s.fascia(0,w,2.5,2.95,0xd8d2be,"MISO",0x2e3431,font:"AvenirNext-Bold",cornice:0xd8d2be)
        s.display(0.12,w*0.38,0.6,2.5,2,grey,.restaurant,riser:grey)
        s.lobby(w*0.38,w*0.6,0.7,0.6,2.5,grey,grey,.restaurant,splay:0.25)
        s.display(w*0.6,w-0.12,0.6,2.5,2,grey,.restaurant,riser:grey)
        s.plinth(0.25,0x34373a);s.chimney(w-0.4,3.5,7.0,9.2,2,width:1.1)
        let datum=s.base
        s.done()
        let r=Shell(world,id,a-s.n*6.2,a);r.m.offset=datum
        r.window(1.7,0.95,3.3,4.5,2,2);r.window(4.4,0.95,3.3,4.5,2,2)
        r.display(3.6,r.w-0.1,0.6,2.5,2,grey,.restaurant,riser:grey);r.fascia(3.5,r.w,2.5,2.95,0xd8d2be,cornice:0xd8d2be)
        r.f.box(1.6,0.02,1.1,0.03,2.65,2.9,0x20272a);r.f.sign("PUMP LANE",0.92,0.12,0.045,2.775,0xf0f0ec,1.6)
        r.plinth(0.25,0x34373a)
        r.done()
    }
    // No. 17A shares the long tiled roof.
    static func cheese(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(74.9,39.7),P(71.2,36.6)), w=s.w, blue=0x2f4a52, wall=0xe9e0c8
        s.walls(4.7,6,wall,open:2.55);s.rear(6,brick,clay)
        s.roof(4.7,7.4,6,dark,wall)
        s.window(w*0.5,1.1,3.25,4.5,2,2)
        s.fascia(0,w,2.55,2.98,blue,"The Little Shop of Cheese",0xf0e3bd,size:0.6,cornice:blue)
        s.display(0.12,w*0.62,0.7,2.5,2,blue,.chocolate,riser:blue,bars:(2,3))
        s.door(w*0.8,0.88,2.42,blue,blue,glazed:0.75)
        s.trough(0.4,w*0.55,0.0,0.45,0x5a4634)
        s.done()
    }
    // No. 19: butcher. The front is inferred.
    static func butcher(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(70.1,36.1),P(65.1,32.1)), w=s.w, green=0x24463a
        s.walls(5.5,7,0x98533d,open:2.6);s.rear(7,brick,clay)
        s.roof(5.5,8.0,7,clay,0x98533d)
        for x in [w*0.2,w*0.5,w*0.8] {s.window(x,0.98,3.5,4.95,2,2,head:.brick,trim:0xb36343)}
        s.band(0,w,5.28,0.2,0xb36343)
        s.fascia(0,w,2.6,3.1,green,"WRENS OF THAME",0xe6cf8c,cornice:green)
        s.display(0.15,w*0.6,0.6,2.6,2,joinery,.reception,riser:0xe9e7df,transom:2.2)
        s.door(w*0.74,0.95,2.5,green,glazed:0.7)
        s.display(w*0.86,w-0.12,0.6,2.6,1,joinery,.reception,riser:0xe9e7df,transom:2.2)
        s.awning(0.15,w-0.15,2.72,1.1,0.5,green,0xefece2)
        s.chimney(0.5,3.5,7.0,9.2,3,width:1.2)
        s.done()
    }
    // Three storeys of brown brick with small sashes, as seen along the street.
    static func georgian(_ world:World,_ id:Int) {
        let s=Shell(world,id,P(65.1,32.1),P(56.9,26.2)), w=s.w, wall=0x93553e, shop=0x3a4a55
        s.walls(7.2,8,wall,open:2.8);s.rear(8,wall,clay)
        s.roof(7.2,9.6,8,dark,wall)
        for i in 0..<4 {
            let x=w*(0.13+0.247*Double(i))
            s.window(x,1.0,3.6,5.05,3,4,head:.brick,trim:0xa65440);s.window(x,0.95,5.8,6.8,3,2,head:.brick,trim:0xa65440)
        }
        s.band(0,w,5.38,0.16,0xa65440);s.f.box(w/2,0.12,w,0.26,6.98,7.15,joinery)
        for (l,r,c,name,kind) in [(0.0,w*0.49,shop,"",WindowDisplay.clothes),(w*0.51,w,0xe2ddd0,"",.fabrics)] {
            let q=r-l
            s.fascia(l,r,2.75,3.25,c,name,cornice:c)
            for x in [l+0.14,r-0.14] {s.pilaster(x,0.26,2.75,c)}
            s.display(l+0.28,l+q*0.62,0.6,2.7,2,c,kind,riser:c,transom:2.25);s.door(l+q*0.78,0.95,2.6,c,c,glazed:0.7)
        }
        s.chimney(0.6,4,8.4,10.6,3,width:1.4,brick:0x8a4a38);s.chimney(w-0.6,4,8.4,10.6,3,width:1.4,brick:0x8a4a38)
        s.pipe(w*0.5,0,7)
        s.done()
    }
    // No. 20: the tall white shop at the Town Hall end, with a lower range behind.
    static func whiteBlock(_ world:World,_ id:Int) {
        let p=P(34.6,9.1), q=P(52.5,23.2), end=P(29.5,15.7), teal=0x1f6a72, along=normalize(q-p)
        let cut=p+along*10.5, deep=8.3
        // Lower range along Buttermarket. Its windows are inferred.
        let l=Shell(world,id,q,cut), v=l.w
        l.walls(5.6,8,white,open:-0.7);l.roof(5.6,8.0,8,clay,white)
        for i in 0..<4 {l.window(v*(0.125+0.25*Double(i)),1.05,3.55,5.0,3,4)}
        for i in 0..<2 {
            let o=v*0.5*Double(i), c=i==0 ? 0x5c6a58:0x2e3b52
            l.fascia(o+0.1,o+v*0.5-0.1,2.6,3.05,c,cornice:c)
            l.display(o+0.2,o+v*0.31,0.6,2.55,2,joinery,i==0 ? .fabrics:.chocolate,riser:c,transom:2.1);l.door(o+v*0.39,0.95,2.5,c,glazed:0.7)
        }
        l.plinth(0.25,0x3b3d40);l.chimney(v*0.5,4,7.2,9.3,3,width:1.3)
        l.done()
        // Tall end: a clipped gable above a skirt of tiles.
        let s=Shell(world,id,cut,p), w=s.w
        let e=Shell(world,id,p,end), t=e.w, datum=e.base
        s.m.offset=datum
        let tall=0xf4f2ec
        s.walls(7.9,deep,tall);s.plinth(0.55,tall)
        s.roof(8.0,11.6,deep,clay,tall,right:0.45,over:0.35)
        s.f.box(w/2,0.16,w,0.34,7.72,7.98,tall)
        s.bay(w*0.62,2.3,0.55,3.95,5.4,tall,3,2,cap:0x6d7276)
        s.window(w*0.2,1.05,3.95,5.4,2,2);for x in [w*0.2,w*0.62] {s.window(x,1.05,6.15,7.3,2,2)}
        s.fascia(w*0.3,w,2.75,3.3,teal,cornice:teal,z:0.35,lead:true)
        s.display(w*0.3,w,0.75,2.75,4,teal,.clothes,riser:tall,z:0.35)
        s.door(w*0.14,0.95,2.5,teal,glazed:0.8)
        s.done()
        e.m.offset=datum
        e.f.box(t/2,0.16,t,0.34,7.72,7.98,tall)
        e.face([e.f.pos(-0.3,0.55,7.95),e.f.pos(t+0.3,0.55,7.95),e.f.pos(t,0.0,8.7),e.f.pos(0,0.0,8.7)],clay,V(0,1,0))
        e.casement(t*0.5,1.5,9.0,9.8,2,1,2)
        e.bay(t*0.5,2.5,0.6,3.95,5.4,tall,3,2,cap:0x6d7276);e.window(t*0.5,1.35,6.15,7.3,2,2)
        e.fascia(0,t,2.75,3.3,teal,"WHITE STUFF",0xf5f3ee,font:"AvenirNext-Bold",cornice:teal,z:0.35,lead:true)
        e.display(0,t*0.38,0.75,2.75,2,teal,.clothes,riser:tall,z:0.35)
        e.lobby(t*0.38,t*0.62,0.9,0.75,2.75,teal,teal,.clothes,riser:tall)
        e.display(t*0.62,t,0.75,2.75,2,teal,.clothes,riser:tall,z:0.35)
        e.f.rod(e.f.pos(0,0.2,-0.5),e.f.pos(0,0.2,0.75),0.33,tall,20);e.f.rod(e.f.pos(0,0.2,0.75),e.f.pos(0,0.2,2.75),0.3,0x39474c,20);e.f.rod(e.f.pos(0,0.2,2.75),e.f.pos(0,0.2,3.32),0.36,teal,20)
        e.done()
    }
}
