"""Check the view of St Mary's over the Church Meadow practice nets.

Use the EA first returns and bare earth at 1 m resolution, independently
of the game's terrain interpolation and authored church heights. Run after
--test --render. See README for the survey and registration sources.
"""
import numpy as np
import rasterio
from rasterio.windows import Window

from check_windows import load, read
from national_grid import registration


def sightline():
    origin = load('town')['origin']
    grid = registration()

    def positions(points):
        lon, lat = (origin + points/[69060, -111260]).T
        return np.column_stack(grid.transform(lon, lat))

    eye = np.array([-163., -286.])
    tower = np.array([-236.8, -391.9])
    direction = np.array([-15., -30.])/np.hypot(15, 30)
    right = direction[::-1]*[-1, 1]
    pitch = .03
    focal = 288/np.tan(np.deg2rad(67/2))

    def project(p, height):
        ray = p-eye
        up = height-eye_height
        forward = ray@direction
        depth = forward*np.cos(pitch)+up*np.sin(pitch)
        x = 511.5+focal*(ray@right)/depth
        y = 287.5-focal*(up*np.cos(pitch)-forward*np.sin(pitch))/depth
        return x, y

    with rasterio.open('build/ground.tif') as dtm, rasterio.open('build/first.tif') as first:
        assert first.crs.to_epsg()==27700 and first.transform==dtm.transform
        eye_height = next(dtm.sample(positions(eye[None])))[0]+1.67
        row, col = first.index(*positions(tower[None])[0])
        box = Window(col-12, row-12, 25, 25)
        surface = first.read(1, window=box)
        ground = dtm.read(1, window=box)
        # Isolate the crossing tower above the adjoining roof slopes.
        high = surface-ground>22
        assert 60<=high.sum()<=110
        rows, cols = np.where(high)
        east, north = first.transform*(col-12+cols+.5, row-12+rows+.5)
        coords = np.column_stack(grid.transform(east,north,direction='INVERSE'))
        centre = np.median((coords-origin)*[69060,-111260],axis=0)
        top = np.median(surface[high])
        offset = np.linalg.norm(centre-tower)
        assert offset<2
        print(f'{high.sum()} tower returns, centre offset {offset:.2f} m, median top {top:.2f} m ODN')
        # Trace at half-metre intervals up to the near side of the tower.
        # A first return at a mesh fence represents its envelope.
        fraction = np.linspace(.01,.94,260)
        points = eye+(tower-eye)*fraction[:,None]
        heights = np.array([s[0] for s in first.sample(positions(points))])
        assert np.all((heights>60)&(heights<100))
        _, skyline = project(points, heights)
        peak = skyline.argmin()
        distance = np.linalg.norm(points[peak]-eye)
        assert 10<distance<17
        margin = eye_height+fraction[peak]*(top-eye_height)-heights[peak]
        assert margin>0 and np.all(eye_height+fraction*(top-eye_height)>heights)
        print(f'Highest foreground angle at {distance:.2f} m, tower ray clears it by {margin:.2f} m')

    r,g,b = read('build/stop-20.png')
    assert r.shape==(576,1024)
    x,y = project(centre,top)
    # Search for pale warm stone against blue sky in the tower's upper band.
    # Require a run of pixels to reject stray net wires and thin highlights.
    left, right_edge = round(x)-36, round(x)+37
    low = round(y)-16
    stone = ((r>b)&(r>90))[low:low+29,left:right_edge]
    cols = np.flatnonzero(stone.sum(axis=0)>=4)
    assert len(cols)>24
    measured_x = left+(cols[0]+cols[-1])/2
    measured_y = low+np.median(np.argmax(stone[:,cols],axis=0))
    print(f'Tower projected ({x:.1f}, {y:.1f}), rendered ({measured_x:.1f}, {measured_y:.1f}) px')
    assert abs(measured_x-x)<7 and abs(measured_y-y)<6
    # The upper horizontal frame of the nets crosses the near tower face.
    # Test its contrast against stone as well as the row of the crossing.
    u,v = round(x),round(skyline[peak])
    band = g[v-10:v+11,u-4:u+5].mean(axis=1)
    rail = v-10+band.argmin()
    print(f'Practice net top projected at row {skyline[peak]:.1f}, observed at {rail}')
    assert abs(rail-skyline[peak])<7 and np.median(band)-band.min()>30
    assert rail-measured_y>10


if __name__=='__main__':
    sightline()
