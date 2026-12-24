"""Street-level regression views for the residential roof trim."""
from pathlib import Path
import numpy as np
from PIL import Image


def frame(name):
    with Image.open(Path('build')/(name+'.png')) as im:
        assert im.size==(1200,800)
        return np.asarray(im.convert('RGB'),float)


def verge(image,left,right):
    # Interpolate just the sloping roofline, excluding the apex cap and
    # eave joint. Search across the board for light, neutral paint. Sky is
    # blue and the brick below the roof is much redder than the board.
    x0,y0=left
    x1,y1=right
    x=np.arange(x0,x1)
    y=np.rint(y0+(x-x0)*(y1-y0)/(x1-x0)).astype(int)
    strip=image[y[None,:]+np.arange(-12,15)[:,None],x]
    r,g,b=strip.transpose(2,0,1)
    paint=(r>185)&(g>170)&(b>150)&(b-r<10)&(r-b<53)
    # The first trim pass clipped to white in direct sun.
    assert paint.any() and np.mean(r[paint]>=254)<.25
    return paint.sum(axis=0)


marston=frame('marston-row')
glenham=frame('glenham-west')
for name,widths in [('Marston',verge(marston,(147,198),(312,264))),
                    ('Glenham',verge(glenham,(325,195),(373,281)))]:
    print(name,'median board width in vertical pixels',np.median(widths),
          'visible fraction',round(np.mean(widths>=2),3))
    assert np.mean(widths>=2)>.85

# The old false gutter crossed this patch of sunlit brick below the rake.
x=np.arange(166,302)
y=np.rint(211+.417*(x-145)).astype(int)
band=glenham[y[None,:]+np.arange(-3,6)[:,None],x]
red=np.median(band[:,:,0],axis=1)
print('Glenham minimum median red across previous gutter',red.min())
assert red.min()>130


def slate_patch(root):
    # Slate above the house on the left, to the right of its front gable. The
    # gable was added in December 2026 and covers part of the first patch.
    # Average each 3x3 group before comparing with the normal street view.
    y,x=np.mgrid[160:220,0:310]
    mask=(x>150)&(x<217)&(y>194-.071*x)&(y<202-.076*x)
    def read(name,factor):
        with Image.open(root/f'glenham-{name}.png') as im:
            assert im.size==(1200*factor,800*factor)
            crop=im.crop((0,160*factor,310*factor,220*factor)).convert('RGB')
            samples=np.asarray(crop,float).reshape(60,factor,310,factor,3)
            return samples.mean(axis=(1,3,4))[mask]
    normal=read('west',1)
    reference=read('supersample',3)
    error=np.abs(normal-reference)
    print('Glenham slate, mean absolute and p95 intensity error, contrast',
          np.round([error.mean(),np.percentile(error,95),normal.std()],2))
    return error.mean(),np.percentile(error,95),normal.std()


error,p95,contrast=slate_patch(Path('build'))
# Require a 10% improvement on both statistics over the unfiltered
# material, while retaining variation between neighbouring roof tiles.
assert error<.9*4.413 and p95<.9*12.35 and 1.0<contrast<7
