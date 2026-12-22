import bpy,json,math,sys,numpy as np
from mathutils import Vector
RES,SPP=int(sys.argv[-2]),int(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene
d=json.load(open('/tmp/logo/work/tg.json'))
FIX=[(.690,.541,.243),(.906,.376,.290),(.953,.851,.541),(.945,.776,.353),(.62,.831,.816),(.604,.42,.235),(.702,.635,.494)]
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def nodes(name):
    m=bpy.data.materials.new(name);m.use_nodes=True;return m,m.node_tree.nodes,m.node_tree.links
m,N,L=nodes('steel');b=N['Principled BSDF']
col=N.new('ShaderNodeVertexColor');col.layer_name='Col'
tc=N.new('ShaderNodeTexCoord')
def noise(sc,det=8,r=.6,vec=None):
    n=N.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=sc;n.inputs['Detail'].default_value=det;n.inputs['Roughness'].default_value=r;L.new(vec or tc.outputs['Object'],n.inputs['Vector']);return n.outputs['Fac']
def ramp(f,a,b0):
    r=N.new('ShaderNodeMapRange');r.inputs[1].default_value=a;r.inputs[2].default_value=b0;L.new(f,r.inputs[0]);return r.outputs[0]
def mix(f,a,bc,mode='MIX'):
    x=N.new('ShaderNodeMix');x.data_type='RGBA';x.blend_type=mode;L.new(f,x.inputs[0])
    (L.new(a,x.inputs[6]));
    if isinstance(bc,tuple):x.inputs[7].default_value=bc
    else:L.new(bc,x.inputs[7])
    return x.outputs[2]
mp=N.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(5,5,.6);L.new(tc.outputs['Object'],mp.inputs['Vector'])
c=mix(ramp(noise(3.2),.52,.68),col.outputs['Color'],(.09,.035,.014,1))
c=mix(ramp(noise(1.6,6,.6,mp.outputs[0]),.55,.75),c,(.02,.017,.015,1))
geo=N.new('ShaderNodeNewGeometry');pt=ramp(geo.outputs['Pointiness'],.515,.58)
c=mix(pt,c,(.42,.40,.36,1));L.new(c,b.inputs['Base Color'])
L.new(ramp(noise(7),.2,.9),b.inputs['Roughness']);b.inputs['Metallic'].default_value=.55
bp=N.new('ShaderNodeBump');bp.inputs['Strength'].default_value=.35;bp.inputs['Distance'].default_value=.03;L.new(noise(9,10,.65),bp.inputs['Height']);L.new(bp.outputs[0],b.inputs['Normal'])
g,GN,GL=nodes('eye');e=GN.new('ShaderNodeEmission');e.inputs[0].default_value=(1,.03,.012,1);e.inputs[1].default_value=7;GL.new(e.outputs[0],GN['Material Output'].inputs[0])
for q in d:
    v=np.array(q['v'],np.float32).reshape(-1,3);v=np.stack([v[:,0],-v[:,2],v[:,1]],1);cu=np.array(q['cu']).reshape(-1,4)
    pal=np.array(q['pal'][:8]);key=(cu[:,0]*255+.5).astype(int);kind=(cu[:,2]*255+.5).astype(int);C=np.ones((len(v),4),np.float32)
    vc=np.array(q['c']).reshape(-1,3) if q['c'] else np.zeros((len(v),3))
    for i,k in enumerate(key):C[i,:3]=vc[i] if k>14 else (pal[k] if k<8 else FIX[k-8])
    C[:,:3]=lin(C[:,:3])*(.35+.65*cu[:,3:4])*.62
    f=(np.array(q['i'],int) if q['i'] else np.arange(len(v))).reshape(-1,3)[:,::-1];me=bpy.data.meshes.new('m');me.from_pydata(v.tolist(),[],f.tolist())
    a=me.color_attributes.new('Col','FLOAT_COLOR','POINT');a.data.foreach_set('color',C.ravel())
    me.materials.append(m);me.materials.append(g);gl=(kind[f[:,0]]==3)
    me.polygons.foreach_set('material_index',gl.astype(np.int32));o=bpy.data.objects.new(q['n'][-24:],me);S.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.0008);bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(34));o.select_set(False)
    bv=o.modifiers.new('b','BEVEL');bv.width=.012;bv.segments=1;bv.limit_method='ANGLE'
# ground
bpy.ops.mesh.primitive_grid_add(x_subdivisions=420,y_subdivisions=420,size=60);gr=bpy.context.object
P=np.empty(len(gr.data.vertices)*3,np.float32);gr.data.vertices.foreach_get('co',P);P=P.reshape(-1,3)
from mathutils import noise as mn
for i,p in enumerate(P):
    r=math.hypot(p[0],p[1]);f=min(1,max(.25,(r-4)/6));P[i,2]=(mn.fractal(Vector((p[0]*.35,p[1]*.35,1)),1,2,5)*.22+mn.fractal(Vector((p[0]*1.7,p[1]*1.7,5)),1,2,4)*.07)*f-.05
gr.data.vertices.foreach_set('co',P.ravel());bpy.ops.object.shade_smooth()
gm,N,L=nodes('mud');b=N['Principled BSDF'];tc=N.new('ShaderNodeTexCoord');n=noise(1.1,6);w=ramp(n,.42,.55);b.inputs['Base Color'].default_value=(.016,.012,.010,1);L.new(ramp(n,.40,.60),b.inputs['Roughness'])
bp=N.new('ShaderNodeBump');bp.inputs['Distance'].default_value=.06;L.new(w,bp.inputs['Strength']);L.new(noise(14,10,.7),bp.inputs['Height']);L.new(bp.outputs[0],b.inputs['Normal']);gr.data.materials.append(gm)
# camera
yaw=math.radians(27);dist=12.0;cam=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cam);S.collection.objects.link(co);S.camera=co
dirv=Vector((math.sin(-yaw),-math.cos(yaw),0));co.location=dirv*dist+Vector((0,0,1.0));tgt=Vector((-.1,0,2.75));co.rotation_euler=(tgt-co.location).to_track_quat('-Z','Y').to_euler();cam.angle=math.radians(47)
fw=(tgt-co.location).normalized();rt=fw.cross(Vector((0,0,1))).normalized();up=rt.cross(fw)
# backdrop
sm,N,L=nodes('sky');im=N.new('ShaderNodeTexImage');im.image=bpy.data.images.load('/tmp/logo/work/sky.png');e=N.new('ShaderNodeEmission');e.inputs[1].default_value=1.25;L.new(im.outputs[0],e.inputs[0]);L.new(e.outputs[0],N['Material Output'].inputs[0])
D=34;flat=Vector((fw.x,fw.y,0)).normalized();hw=D*math.tan(cam.angle/2)*1.32;hh=hw*2000/2400;cz=hh*(2*1630/2000-1)
c0=co.location+flat*D;c0.z=cz-.1
me=bpy.data.meshes.new('bd');z=Vector((0,0,1));me.from_pydata([c0-rt*hw-z*hh,c0+rt*hw-z*hh,c0+rt*hw+z*hh,c0-rt*hw+z*hh],[],[(0,1,2,3)]);uv=me.uv_layers.new()
for i,u in enumerate([(0,0),(1,0),(1,1),(0,1)]):uv.data[i].uv=u
me.materials.append(sm);S.collection.objects.link(bpy.data.objects.new('bd',me))
def area(loc,size,en,colr):
    l=bpy.data.lights.new('a','AREA');l.energy=en;l.size=size;l.color=colr;o=bpy.data.objects.new('a',l);o.location=loc;o.rotation_euler=(Vector((0,0,2.4))-o.location).to_track_quat('-Z','Y').to_euler();S.collection.objects.link(o);o.visible_camera=False
area(flat*13+rt*3+Vector((0,0,6.5)),3,7000,(1,.45,.16));area(flat*9-rt*10+Vector((0,0,5)),3,3200,(1,.38,.14));area(flat*5+rt*11+Vector((0,0,7)),3,3200,(1,.5,.2))
area(co.location-rt*7+Vector((0,0,8)),7,520,(.45,.6,.9))
W=bpy.data.worlds.new('w');S.world=W;W.use_nodes=True;W.node_tree.nodes['Background'].inputs[0].default_value=(.10,.11,.15,1);W.node_tree.nodes['Background'].inputs[1].default_value=.55
S.render.engine='CYCLES';S.cycles.samples=SPP;S.cycles.use_denoising=True;S.cycles.device='CPU';S.cycles.max_bounces=5
S.render.resolution_x=S.render.resolution_y=RES;S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast' if 'AgX - Medium High Contrast' in [l.name for l in S.view_settings.bl_rna.properties['look'].enum_items] else 'None'
S.render.filepath='/tmp/logo/work/beauty.png';bpy.ops.render.render(write_still=True)
# masks: object silhouette / normals via workbench-like override
def override(kind):
    mm,N,L=nodes('o'+kind);em=N.new('ShaderNodeEmission');L.new(em.outputs[0],N['Material Output'].inputs[0])
    if kind=='n':
        g=N.new('ShaderNodeNewGeometry');v=N.new('ShaderNodeVectorMath');v.operation='MULTIPLY_ADD';v.inputs[1].default_value=(.5,)*3;v.inputs[2].default_value=(.5,)*3;L.new(g.outputs['Normal'],v.inputs[0]);L.new(v.outputs[0],em.inputs[0])
    else:
        r=N.new('ShaderNodeObjectInfo');L.new(r.outputs['Random'],em.inputs[0])
    return mm
S.view_settings.view_transform='Raw';S.view_settings.look='None';S.cycles.samples=8;S.cycles.use_denoising=False
for o in list(S.objects):
    if o.name.startswith('bd') or o==gr:o.hide_render=True
S.render.film_transparent=True;S.cycles.max_bounces=0
for k in'n':S.view_layers[0].material_override=override(k);S.render.filepath=f'/tmp/logo/work/pass_{k}.png';bpy.ops.render.render(write_still=True)
