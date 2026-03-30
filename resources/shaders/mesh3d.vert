#version 460 core

layout (location = 0) in vec3 a_position;
layout (location = 1) in vec3 a_normal;
layout (location = 2) in vec3 a_color;
layout (location = 3) in vec2 a_uv;

out vec3 v_world_pos;
out vec3 v_normal;
out vec3 v_color;
out vec2 v_uv;

uniform mat4 u_model;
uniform mat4 u_view_proj;

void main() {
  vec4 world_pos = u_model * vec4(a_position, 1.0);
  v_world_pos = world_pos.xyz;
  v_normal = mat3(u_model) * a_normal;  // Assuming uniform scale
  v_color = a_color;
  v_uv = a_uv;

  gl_Position = u_view_proj * world_pos;
}