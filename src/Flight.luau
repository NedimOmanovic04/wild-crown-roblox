-- Screen forward follows the pitch and yaw of the camera. A neutral
-- stick hovers. Strafe stays level so the player can circle a target.
return function(x,z,yaw,pitch,V)
    local magnitude=math.max(1,math.sqrt(x*x+z*z))
    local side,forward=x/magnitude,-z/magnitude
    local planar=forward*math.cos(pitch)
    local s,c=math.sin(yaw),math.cos(yaw)
    return V.new(side*c-planar*s,0,-side*s-planar*c),-forward*math.sin(pitch)
end
