local rb=require("@lune/roblox")
local V,C,E=rb.Vector3,rb.CFrame,rb.Enum
local G={V=V,C=C,E=E,I=rb.Instance,col=rb.Color3.fromHex,v=V.new,cf=C.new,rot=C.Angles}
function G.make(class,parent,name)
    local o=rb.Instance.new(class)
    o.Name=name or class
    o.Parent=parent
    return o
end

function G.part(parent, pos, size, color, kind, material, name)
    local p=G.make(kind=="Wedge" and "WedgePart" or "Part",parent,name or "Part")
    p.Size=size
    p.CFrame=typeof(pos)=="Vector3" and C.new(pos) or pos
    p.Color=type(color)=="string" and G.col(color) or color
    p.Material=E.Material[material or "SmoothPlastic"]
    if kind=="Cylinder" or kind=="Ball" then p.Shape=E.PartType[kind] end
    p.TopSurface=E.SurfaceType.Smooth
    p.BottomSurface=E.SurfaceType.Smooth
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    return p
end

function G.model(parent,name,pos)
    local m=G.make("Model",parent,name)
    local root=G.part(m,pos or V.new(),V.new(0.1,0.1,0.1),"FFFFFF",nil,nil,"Pivot")
    root.Transparency=1
    root.CastShadow=false
    root.CanQuery=false
    m.PrimaryPart=root
    return m
end

function G.segment(parent,a,b,width,depth,color,material)
    local up=(b-a).Unit
    local axis=math.abs(up.Z)>0.99 and V.new(1,0,0) or V.new(0,0,1)
    local right=up:Cross(axis).Unit
    return G.part(parent,C.fromMatrix((a+b)/2,right,up,right:Cross(up)),V.new(width,(b-a).Magnitude+0.02,depth),color,nil,material)
end

function G.disc(parent,pos,r,h,color,material,name)
    return G.part(parent,C.new(pos)*C.Angles(0,0,math.pi/2),V.new(h,r*2,r*2),color,"Cylinder",material,name)
end

function G.tri(parent,a,b,c,color,material,thick)
    local ab,ac,bc=b-a,c-a,c-b
    if ab.Magnitude>ac.Magnitude and ab.Magnitude>bc.Magnitude then c,a=a,c
    elseif ac.Magnitude>ab.Magnitude and ac.Magnitude>bc.Magnitude then a,b=b,a end
    ab,ac,bc=b-a,c-a,c-b
    local right=ac:Cross(ab).Unit
    local up=bc:Cross(right).Unit
    local back=bc.Unit
    local h=math.abs(ab:Dot(up))
    if h<0.01 then return end
    local function side(x,dir,pixel)
        local depth=math.abs((x-a):Dot(back))
        if depth<0.008 then return end
        return G.part(parent,C.fromMatrix((a+x)/2,right*dir,up,back*dir),V.new(thick or 0.04,h,depth),color,"Wedge",material,pixel)
    end
    side(b,1,"Facet")
    side(c,-1,"Facet")
end

function G.cone(parent,base,r,h,colors,count,mat,phase,skew)
    count=count or 6
    local function node(i)
        local theta=(phase or 0)+math.pi*2*i/count
        return base+V.new(math.cos(theta)*r,0,math.sin(theta)*r)
    end
    for i=1,count do
        G.tri(parent,base+V.new(0,h,0)+(skew or V.new()),node(i-1),node(i),colors[(i-1)%#colors+1],mat,0.08)
    end
end

-- Bevelled silhouettes with flat coloured faces.
function G.chamfer(parent,cf,size,color,cut,material)
    local w,h,d=size.X,size.Y,size.Z
    local inset=math.min(w,d)*(cut or 0.20)
    G.part(parent,cf,V.new(w-2*inset,h,d),color,nil,material)
    for _,x in {-1,1} do
        -- Separate the side strips so the top never has overlapping faces.
        G.part(parent,cf*C.new(x*(w-inset)*.5,0,0),V.new(inset,h,d-2*inset),color,nil,material)
        for _,z in {-1,1} do
            local u,b=V.new(x,0,0),V.new(0,0,-z)
            local p=V.new(x*(w-inset)*0.5,0,z*(d-inset)*0.5)
            G.part(parent,cf*C.fromMatrix(p,u:Cross(b),u,b),V.new(h,inset,inset),color,"Wedge",material)
        end
    end
end
return G
