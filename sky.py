"""Generate a seamless equirectangular daylight environment for the renderer."""
import numpy as np
from scipy.ndimage import map_coordinates
import rasterio

rng=np.random.default_rng(1284)
w,h=3072,1536
theta=np.linspace(-np.pi,np.pi,w,endpoint=False,dtype='f')
alt=np.linspace(np.pi/2,-np.pi/2,h,dtype='f')[:,None]
up=np.sin(alt)
x=np.cos(alt)*np.sin(theta)
z=np.cos(alt)*np.cos(theta)
def fade(v):
    v=np.clip(v,0,1)
    return v*v*(3-2*v)
def blend(a,b,t):
    return np.array(a,dtype='f')+(np.array(b,dtype='f')-a)*t[...,None]
sky=blend([241,230,207],[71,138,209],1-np.exp(-np.maximum(0,up)*4.3))
sky=blend(sky,[27,80,154],fade((up-0.42)/0.58))
plane=1/(np.maximum(up,0)+0.085)
cloud=np.zeros((h,w),dtype='f')
for k in range(8):
    noise=rng.normal(size=(512,512)).astype('f')
    freq=2**k*1.65
    cloud+=map_coordinates(noise,[x*plane*freq,z*plane*freq*0.68],mode='grid-wrap',order=1,prefilter=False)*(0.59**k)
sun=np.maximum(0,0.68*x+0.55*up-0.48*z)
cloudAmount=fade((cloud-0.03)/1.3)*fade(up*9)*0.84
clouds=blend([255,254,245],[177,197,216],fade((cloud-0.6)/2))
sky=blend(sky,clouds,cloudAmount)
sky+=sun[...,None]**12*np.array([56,43,29])
# Join the fogged terrain to the environment below the horizon. Keep a
# low belt of haze for distant ridges and crowns seen from street level.
sky=blend([200,215,220],sky,fade((up-0.034)/0.11))
with rasterio.open('Daylight.png','w',driver='PNG',width=w,height=h,count=3,dtype='uint8') as out:
    out.write(np.clip(sky,0,255).astype('uint8').transpose(2,0,1))
