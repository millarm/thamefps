"""Audit the wider terrain and estimate horizon elevation against first returns."""
import numpy as np
import shapely as sh
from scipy.ndimage import map_coordinates

from fringe import X, Z, bounds, inputs, read


def skyline(p, heading, grid, en, first, trees, roofs):
    # One ray per degree looking out of town. Ignore the first 25 m so
    # foreground verges from the town model cannot hide a missing backdrop.
    angle = np.radians(heading + np.arange(-60,61))
    direction = np.column_stack((np.cos(angle), np.sin(angle)))
    d = np.arange(25,351)
    xy = p+direction[:,None,:]*d[None,:,None]

    def heights(q):
        return map_coordinates(grid, [(q[...,1]-Z[0])/10,(q[...,0]-X[0])/10],order=1)

    eye = heights(p[None,:])[0]+1.67
    e,n = en(xy[...,0],xy[...,1])
    surface = first[(bounds[3]-n).astype(int),(e-bounds[0]).astype(int)]
    observed = np.arctan((surface-eye)/d).max(axis=1)
    bare = np.arctan((heights(xy)-eye)/d).max(axis=1)
    fitted = bare.copy()
    # Use approximate crown ellipses and the actual generated roof faces.
    for x,z,h,r in trees:
        delta = np.array([x,z])-p
        dist = np.linalg.norm(delta)
        if not 25 <= dist <= 350:
            continue
        along = (direction*delta).sum(axis=1)
        across = np.abs(direction[:,0]*delta[1]-direction[:,1]*delta[0])
        ok = (along>0)&(across<r)
        if not ok.any():
            continue
        base = heights(np.array([[x,z]]))[0]
        top = base + h*(.6+.4*np.sqrt(1-(across[ok]/r)**2))
        fitted[ok] = np.maximum(fitted[ok],np.arctan((top-eye)/along[ok]))
    for roof in roofs:
        for tri in roof:
            a = np.array(tri)
            xz = a[:,[0,2]]-p
            if np.linalg.norm(xz[0])>425:
                continue
            cross = direction[:,0,None]*xz[:,1]-direction[:,1,None]*xz[:,0]
            for i,j in [(0,1),(1,2),(2,0)]:
                hits = np.where((cross[:,i]>0)!=(cross[:,j]>0))[0]
                t = cross[hits,i]/(cross[hits,i]-cross[hits,j])
                dist = ((xz[i]+(xz[j]-xz[i])*t[:,None])*direction[hits]).sum(axis=1)
                ok = (dist>=25)&(dist<=350)
                y = a[i,1]+(a[j,1]-a[i,1])*t[ok]
                fitted[hits[ok]] = np.maximum(fitted[hits[ok]],np.arctan((y-eye)/dist[ok]))
    return [np.degrees(np.abs(curve-observed)).mean() for curve in (bare,fitted)]


def rendered_skyline(grid, en, local, first):
    # Project actual one-metre first returns into the 51-degree Wenman
    # camera. Dark foreground objects in this open view lie below the skyline.
    from check_map import read as pixels
    rgb = pixels('fringe-south')
    assert rgb.shape == (3,576,1024)
    horizon = np.argmax((rgb[2]<185) & (rgb[0]<189), axis=0)
    p = np.array([1088.,1098.8])
    eye = map_coordinates(grid, [[(p[1]-Z[0])/10],[(p[0]-X[0])/10]],order=1)[0]+1.67
    forward = np.array([22.,81.2])
    forward /= np.linalg.norm(forward)
    right = forward[::-1]*[-1,1]
    pitch = -.06
    focal = 288/np.tan(np.radians(51/2))
    # Project each local cell centre. Use an eight-pixel bin for both
    # images to retain fine skyline peaks without requiring sub-cell alignment.
    x,y = en(*p)
    r,c = int(bounds[3]-y),int(x-bounds[0])
    rows,cols = np.mgrid[r-360:r+361,c-360:c+361]
    a,b = local(bounds[0]+cols+.5,bounds[3]-rows-.5)
    delta = np.stack((a-p[0], b-p[1]),axis=-1)
    dist = np.linalg.norm(delta,axis=-1)
    height = first[rows,cols]-eye
    along = np.sum(delta*forward,axis=-1)
    side = np.sum(delta*right,axis=-1)
    depth = along*np.cos(pitch)+height*np.sin(pitch)
    up = height*np.cos(pitch)-along*np.sin(pitch)
    valid = (dist>=25)&(dist<=350)&(depth>0)&(np.abs(side)*focal < depth*512)
    col = ((512+focal*side[valid]/depth[valid])/8).astype(int)
    projected = np.full(128,np.inf)
    np.minimum.at(projected,col,287.5-focal*up[valid]/depth[valid])
    error = np.abs(horizon.reshape(128,8).min(axis=1)-projected)
    print('Wenman skyline absolute pixel errors, median, 90th percentile and maximum',
          np.percentile(error,[50,90,100]).round(2))
    # Some newer houses in OS OpenMap Local occupy previously open land.
    # Retain the raw first-return errors and check those houses separately
    # against their projected triangles. This tests placement, not roof height.
    updated = projected.copy()
    for roof in read('wenman')['roofs']:
        for tri in roof:
            v = np.array(tri)
            xz = v[:,[0,2]]-p
            h = v[:,1]-eye
            along = (xz*forward).sum(axis=1)
            depth = along*np.cos(pitch)+h*np.sin(pitch)
            if depth.min()<=0:
                continue
            x = 512+focal*(xz*right).sum(axis=1)/depth
            y = 287.5-focal*(h*np.cos(pitch)-along*np.sin(pitch))/depth
            for i,j in [(0,1),(1,2),(2,0)]:
                t = np.linspace(0,1,1+max(2,int(abs(x[j]-x[i])*2)))
                cols = np.floor((x[i]+t*(x[j]-x[i]))/8).astype(int)
                valid = (cols>=0)&(cols<128)
                np.minimum.at(updated,cols[valid],y[i]+t[valid]*(y[j]-y[i]))
    changed = updated < projected
    adjusted = np.abs(horizon.reshape(128,8).min(axis=1)-updated)
    print('New roof bins',changed.sum(),'combined skyline errors',
          np.percentile(adjusted,[50,90,100]).round(2))
    assert np.isfinite(error).all() and np.median(error)<5
    assert 0<changed.sum()<20 and np.median(adjusted[changed])<4
    assert np.median(adjusted)<5 and np.percentile(adjusted,90)<20


if __name__ == '__main__':
    town, en, local, _, (_, first, _) = inputs()
    data = read('fringe')
    grid = np.array(data['ground']).reshape(len(Z),len(X))
    assert np.array_equal(grid[17:242,30:341].ravel(),read('survey')['elevation'])
    area = sh.Polygon(town['boundary'])
    limit = sh.box(X[0],Z[0],X[-1],Z[-1])
    assert limit.contains(area.buffer(370))
    trees = np.array(data['groves'])
    assert not sh.contains_xy(area,*trees[:,:2].T).any()
    assert sh.contains_xy(limit,*trees[:,:2].T).all()
    for roof in data['roofs']:
        for tri in roof:
            poly = sh.Polygon(np.array(tri)[:,[0,2]])
            assert limit.contains(poly) and not area.intersects(poly)
    print(len(trees),'crowns,',len(data['roofs']),'roofs, shared terrain matches')
    for p, heading in [((-952.39,-618.90),-120),((1088,1098.8),90),((1461,544),5),((-1398,75),180)]:
        old, new = skyline(np.array(p), heading, grid/100, en, first, trees, data['roofs'])
        print(p, 'mean absolute elevation error in degrees',round(old,2),'to',round(new,2))
        assert new < old
    rendered_skyline(grid/100, en, local, first)
