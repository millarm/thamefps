"""Paint the sky of the live game: late sun, lit cumulus and high cirrus.

Daylight.png from sky.py stays the plain sky for checks against photographs.
The clouds are invented. The sun stands where the shadows put it.
"""
import sys

import numpy as np
from scipy.ndimage import map_coordinates
import rasterio

rng = np.random.default_rng(4117)
w = int(sys.argv[1]) if len(sys.argv) > 1 else 4096
h = w//2
theta = np.linspace(-np.pi, np.pi, w, endpoint=False, dtype='f')
alt = np.linspace(np.pi/2, -np.pi/2, h, dtype='f')[:, None]
up = np.sin(alt)*np.ones((1, w), dtype='f')
# The middle of the panorama is world -z and its right half is world +x.
x, z = np.cos(alt)*np.sin(theta), -np.cos(alt)*np.cos(theta)
S = np.array([-1.38, 1, .77])
S /= np.linalg.norm(S)
toward = x*S[0]+up*S[1]+z*S[2]


def fade(v):
    v = np.clip(v, 0, 1)
    return v*v*(3-2*v)


def mix(a, b, t):
    return np.asarray(a, 'f')+(np.asarray(b, 'f')-np.asarray(a, 'f'))*t[..., None]


tables = [rng.normal(size=(256, 256)).astype('f') for _ in range(8)]


def noise(u, v, octaves, gain=.5, first=0):
    total, size = np.zeros_like(u), 0
    for k in range(octaves):
        f = 2**k
        # Smooth interpolation hides the lattice in the broad octaves.
        order = 3 if k < 4 else 1
        total += gain**k*map_coordinates(tables[(k+first) % 8], [(u*f+17.3*k) % 256, (v*f+9.1*k) % 256], mode='grid-wrap', order=order)
        size += gain**(2*k)
    return total/size**.5


# Blue deepens overhead and away from the sun, and warms at the horizon.
base = np.clip(up, 0, 1)
sky = mix([.56, .69, .80], [.115, .30, .62], 1-np.exp(-base*3.6))
sky = mix(sky, [.045, .135, .36], fade((base-.35)/.65))
glare = np.clip(.5+.5*toward, 0, 1)
sky *= (1-.20*(1-glare))[..., None]
sky = mix(sky, [1.0, .80, .55], np.exp(-base*7)*glare**5*.75)
sky = sky+(glare**28)[..., None]*np.array([.30, .22, .11], 'f')

# Clouds lie on flat layers, so they shrink towards the horizon.
dist = 1/(np.maximum(up, 0)+.075)
u, v = x*dist, z*dist


def billow(u, v, octaves):
    """Rounded heads with creases between them."""
    total, size = np.zeros_like(u), 0
    for k in range(octaves):
        f = 2.07**k
        q = map_coordinates(tables[(k+2) % 8], [(u*f+31.7*k) % 256, (v*f+3.9*k) % 256], mode='grid-wrap', order=3 if k < 5 else 1)
        total += .60**k*(.62-abs(q))
        size += .60**k
    return total/size


def cumulus(u, v, detail=8):
    a, b = noise(u*1.6+40, v*1.6, 3, first=3), noise(u*1.6, v*1.6+70, 3, first=5)
    p, q = u+.10*a, v+.10*b
    shape = noise(p*1.55+11, q*1.55+5, 4, .5)
    cover = .55*noise(u*.42+90, v*.42+31, 2, first=6)
    return np.clip(shape*.55+cover*.55+billow(p*3.3, q*3.3, detail)*1.25-.16, 0, 1.6)


d = cumulus(u, v)
# March through the layer towards the sun for the shaded sides.
shadow = np.zeros_like(d)
ray = S[[0, 2]]/np.hypot(S[0], S[2])
for i in range(1, 7):
    shadow += cumulus(u+ray[0]*.030*i, v+ray[1]*.030*i, 5)*(1.05-.12*i)
light = np.exp(-shadow*.62)
edge = np.exp(-d*3.2)
phase = .72+.65*glare**9
warm = np.array([1.12, .97, .78], 'f')
lit = (light*(.72+.42*(1-edge))*phase)[..., None]*warm
body = mix([.34, .42, .55], [.55, .60, .68], np.clip(light+.25*edge, 0, 1))
cloud = body*.80+lit*.86
cloud = cloud+(edge*glare**14*.9)[..., None]*np.array([1, .86, .62], 'f')
alpha = 1-np.exp(-d*5.4)
alpha *= fade((up-.035)/.13)
# Distant clouds take on the colour of the air.
cloud = mix(cloud, mix([.70, .77, .84], [1.0, .84, .64], glare**5), np.exp(-base*8.5)*.75)

streak = noise(u*.8+v*.3+3, v*3.1-u*1.1+8, 8, .66, first=2)
thin = fade((streak-.15)/1.9)*fade((up-.10)/.25)*.42
sky = mix(sky, mix([.80, .85, .92], [1.12, 1.0, .84], glare**3), thin)
sky = sky*(1-alpha[..., None])+cloud*alpha[..., None]
# Join the haze over the fields, as sky.py does.
low = mix([.578, .680, .716], [.86, .74, .58], glare**6)
sky = low+(sky-low)*fade((up-.030)/.11)[..., None]
sky = np.clip(sky, 0, None)
# Roll bright cloud off softly before storing 8 bits.
sky = np.where(sky > .8, .8+.2*(1-np.exp(-(sky-.8)/.2)), sky)
srgb = np.where(sky < .0031308, sky*12.92, 1.055*np.clip(sky, 1e-6, 1)**(1/2.4)-.055)
srgb = srgb*255+rng.random(srgb.shape, dtype='f')-.5
with rasterio.open('Afternoon.jpg', 'w', driver='JPEG', width=w, height=h, count=3, dtype='uint8', quality=94) as out:
    out.write(np.clip(srgb+.5, 0, 255).astype('uint8').transpose(2, 0, 1))
