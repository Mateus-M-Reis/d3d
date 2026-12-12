components {
  id: "orbit"
  component: "/d3d/camera/camera_orbit.script"
  properties {
    id: "target"
    value: "0.0, 0.8, 0.0"
    type: PROPERTY_TYPE_VECTOR3
  }
  properties {
    id: "distance"
    value: "6.2"
    type: PROPERTY_TYPE_NUMBER
  }
  properties {
    id: "pitch"
    value: "-12.0"
    type: PROPERTY_TYPE_NUMBER
  }
}
embedded_components {
  id: "camera"
  type: "camera"
  data: "aspect_ratio: 1.0\nfov: 0.7854\nnear_z: 0.1\nfar_z: 200.0\nauto_aspect_ratio: 1\n"
}
