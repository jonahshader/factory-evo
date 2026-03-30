#version 460 core

in vec3 v_world_pos;
in vec3 v_normal;
in vec3 v_color;
in vec2 v_uv;

out vec4 frag_color;

uniform vec3 u_light_dir;
uniform float u_ambient;
uniform sampler2D u_texture;
uniform bool u_use_texture;

void main() {
  // Simple diffuse lighting
  vec3 normal = normalize(v_normal);
  float diffuse = max(dot(normal, u_light_dir), 0.0);

  vec3 lighting = vec3(u_ambient) + vec3(diffuse);

  // Sample texture if enabled, otherwise use vertex color
  vec3 base_color = u_use_texture ? texture(u_texture, v_uv).rgb : v_color;
  vec3 color = base_color * lighting;

  frag_color = vec4(color, 1.0);
}