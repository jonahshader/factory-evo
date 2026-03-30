#pragma once

#include "base_renderer.h"

#include <glm/glm.hpp>
#include <vector>

// Vertex structure matching mesh3d.vert shader
struct Vertex3D {
  glm::vec3 position;
  glm::vec3 normal;
  glm::vec3 color;
  glm::vec2 uv;

  Vertex3D(const glm::vec3 &pos, const glm::vec3 &norm, const glm::vec3 &col,
           const glm::vec2 &tex_coord = glm::vec2(0.0f))
      : position(pos), normal(norm), color(col), uv(tex_coord) {}
};

// MeshRenderer doesn't use instanced rendering like 2D renderers
// Instead it batches vertices and uses indexed drawing
class MeshRenderer : public BaseRenderer<Vertex3D> {
public:
  MeshRenderer();

  // Add a single triangle
  void add_triangle(const Vertex3D &v0, const Vertex3D &v1, const Vertex3D &v2);

  // Add vertices and indices directly (for complex meshes)
  void add_mesh(const std::vector<Vertex3D> &vertices, const std::vector<unsigned int> &indices);

  // Helper functions to create common shapes
  void add_box(const glm::vec3 &center, const glm::vec3 &size, const glm::vec3 &color);
  void add_ground_plane(const glm::vec3 &center, float size, const glm::vec3 &color);

  // Override begin/end to handle indices
  void begin();
  void end();

  // Set model matrix (defaults to identity)
  void set_model(const glm::mat4 &model);

  // Override set_transform to use u_view_proj uniform
  void set_transform(glm::mat4 view_proj);

  // Lighting uniforms
  void set_light_dir(const glm::vec3 &dir);
  void set_ambient(float ambient);

protected:
  void setup_vertex_attributes() override;
  void render_impl(size_t count) override;
  size_t get_element_count() const override {
    return 1; // Each element is a Vertex3D
  }
  size_t get_bytes_per_element() const override {
    return sizeof(Vertex3D);
  }
  bool uses_base_mesh() const override {
    return false; // We don't use instanced rendering
  }
  const char *get_renderer_name() const override {
    return "MeshRenderer";
  }

private:
  std::vector<unsigned int> indices;
  unsigned int ebo{}; // Element buffer object for indices
  unsigned int index_buffer_size{};

  glm::mat4 model{1.0f};
  glm::vec3 light_dir{0.5f, 1.0f, 0.3f};
  float ambient{0.3f};

  void ensure_ebo_capacity(size_t index_count);
};
