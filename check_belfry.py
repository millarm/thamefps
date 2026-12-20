"""Inspect the actual Metal belfry capture, independently of collision probes."""
import numpy as np
from check_windows import read


def check():
    image=read("build/belfry.png")
    assert image.shape==(3,800,1100)
    red,green,blue=image
    # In the oblique projection the dial is elliptical. Exclude the
    # central hands and the outside minute studs from the numeral band.
    y,x=np.indices(red.shape)
    u,v=(x-531)/65,(477-y)/61
    r=np.hypot(u,v)
    sector=np.rint(np.arctan2(u,v)*6/np.pi).astype(int)%12
    gold=(red>125)&(red-blue>35)&(r>0.59)&(r<0.895)
    counts=np.bincount(sector[gold],minlength=12)
    print("Gold pixels by hour from XII",counts)
    assert min(counts)>24 and counts[4]>2*counts[1] and counts[8]>2*counts[1]
    # The four shadowed openings and the sloped projection of the two
    # stone transoms must remain visible against the dark screen.
    for centre,expected in [(464,353),(500,352),(569,348),(605,347)]:
        column=green[302:403,centre-4:centre+4].mean(axis=1)
        assert abs(302+column.argmax()-expected)<6
        assert min(column[:30].mean(),column[-30:].mean())>5
        assert max(column[:30].mean(),column[-30:].mean())<70
        assert column.max()>145
    # Fine stone detail in two clear areas away from the recesses.
    for patch in [green[244:389,381:423],green[251:386,669:701]]:
        detail=np.abs(np.diff(patch,axis=1)).mean()
        print("Stone mean and adjacent pixel change",patch.mean(),detail)
        assert 125<patch.mean()<215 and 1.5<detail<14


if __name__=="__main__":
    check()
