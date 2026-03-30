#include "mesh3d.cuh"

#include <glad/glad.h>
#include <glm/gtc/type_ptr.hpp>
#include <iostream>

MeshRenderer::MeshRenderer() : BaseRenderer("shaders/mesh3d.vert", "shaders/mesh3d.frag") {
  // Create EBO for indices
  glGenBuffers(1, &ebo);

  // Normalize light direction
  light_dir = glm::normalize(light_dir);

  initialize();
}

void MeshRenderer::begin() {
  BaseRenderer::begin();
  indices.clear();
}

void MeshRenderer::end() {
  BaseRenderer::end();

  // Upload indices
  ensure_ebo_capacity(indices.size());

  if (!indices.empty()) {
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, ebo);
    glBufferSubData(GL_ELEMENT_ARRAY_BUFFER, 0, indices.size() * sizeof(unsigned int),
                    indices.data());
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, 0);
  }
}

void MeshRenderer::setup_vertex_attributes() {
  glBindBuffer(GL_ARRAY_BUFFER, vbo_data);

  // Position (location = 0)
  glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, sizeof(Vertex3D), (void *)0);
  glEnableVertexAttribArray(0);

  // Normal (location = 1)
  glVertexAttribPointer(1, 3, GL_FLOAT, GL_FALSE, sizeof(Vertex3D),
                        (void *)offsetof(Vertex3D, normal));
  glEnableVertexAttribArray(1);

  // Color (location = 2)
  glVertexAttribPointer(2, 3, GL_FLOAT, GL_FALSE, sizeof(Vertex3D),
                        (void *)offsetof(Vertex3D, color));
  glEnableVertexAttribArray(2);

  // UV (location = 3)
  glVertexAttribPointer(3, 2, GL_FLOAT, GL_FALSE, sizeof(Vertex3D), (void *)offsetof(Vertex3D, uv));
  glEnableVertexAttribArray(3);

  // Bind EBO to VAO
  glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, ebo);
}

void MeshRenderer::render_impl(size_t count) {
  if (indices.empty())
    return;

  // Set matrices (shader already bound by parent's render())
  shader.setMatrix4("u_model", model);

  // Set lighting
  shader.setVec3("u_light_dir", light_dir.x, light_dir.y, light_dir.z);
  shader.setFloat("u_ambient", ambient);
  shader.setBool("u_use_texture", false); // No texture support for now

  // Draw indexed
  glDrawElements(GL_TRIANGLES, indices.size(), GL_UNSIGNED_INT, 0);
}

void MeshRenderer::add_triangle(const Vertex3D &v0, const Vertex3D &v1, const Vertex3D &v2) {
  unsigned int base_index = data.size();
  data.push_back(v0);
  data.push_back(v1);
  data.push_back(v2);

  indices.push_back(base_index);
  indices.push_back(base_index + 1);
  indices.push_back(base_index + 2);
}

void MeshRenderer::add_mesh(const std::vector<Vertex3D> &vertices,
                             const std::vector<unsigned int> &mesh_indices) {
  unsigned int base_index = data.size();

  // Add vertices
  data.insert(data.end(), vertices.begin(), vertices.end());

  // Add indices (offset by base_index)
  for (unsigned int idx : mesh_indices) {
    indices.push_back(base_index + idx);
  }
}

void MeshRenderer::add_box(const glm::vec3 &center, const glm::vec3 &size, const glm::vec3 &color) {
  float hx = size.x * 0.5f;
  float hy = size.y * 0.5f;
  float hz = size.z * 0.5f;

  std::vector<Vertex3D> vertices;
  std::vector<unsigned int> box_indices;

  // Front face (Z+)
  glm::vec3 n(0, 0, 1);
  vertices.emplace_back(center + glm::vec3(-hx, -hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, -hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(-hx, hy, hz), n, color);

  // Back face (Z-)
  n = glm::vec3(0, 0, -1);
  vertices.emplace_back(center + glm::vec3(hx, -hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(-hx, -hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(-hx, hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, hy, -hz), n, color);

  // Right face (X+)
  n = glm::vec3(1, 0, 0);
  vertices.emplace_back(center + glm::vec3(hx, -hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, -hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, hy, hz), n, color);

  // Left face (X-)
  n = glm::vec3(-1, 0, 0);
  vertices.emplace_back(center + glm::vec3(-hx, -hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(-hx, -hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(-hx, hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(-hx, hy, -hz), n, color);

  // Top face (Y+)
  n = glm::vec3(0, 1, 0);
  vertices.emplace_back(center + glm::vec3(-hx, hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(-hx, hy, -hz), n, color);

  // Bottom face (Y-)
  n = glm::vec3(0, -1, 0);
  vertices.emplace_back(center + glm::vec3(-hx, -hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, -hy, -hz), n, color);
  vertices.emplace_back(center + glm::vec3(hx, -hy, hz), n, color);
  vertices.emplace_back(center + glm::vec3(-hx, -hy, hz), n, color);

  // Indices (6 faces, 2 triangles each)
  for (unsigned int i = 0; i < 6; i++) {
    unsigned int base = i * 4;
    box_indices.push_back(base + 0);
    box_indices.push_back(base + 1);
    box_indices.push_back(base + 2);
    box_indices.push_back(base + 0);
    box_indices.push_back(base + 2);
    box_indices.push_back(base + 3);
  }

  add_mesh(vertices, box_indices);
}

void MeshRenderer::add_ground_plane(const glm::vec3 &center, float size, const glm::vec3 &color) {
  glm::vec3 normal(0, 1, 0);
  float half_size = size * 0.5f;

  std::vector<Vertex3D> vertices;
  vertices.emplace_back(center + glm::vec3(-half_size, 0, -half_size), normal, color,
                        glm::vec2(0, 0));
  vertices.emplace_back(center + glm::vec3(half_size, 0, -half_size), normal, color,
                        glm::vec2(10, 0));
  vertices.emplace_back(center + glm::vec3(half_size, 0, half_size), normal, color,
                        glm::vec2(10, 10));
  vertices.emplace_back(center + glm::vec3(-half_size, 0, half_size), normal, color,
                        glm::vec2(0, 10));

  std::vector<unsigned int> plane_indices = {0, 1, 2, 0, 2, 3};
  add_mesh(vertices, plane_indices);
}

void MeshRenderer::set_model(const glm::mat4 &m) {
  model = m;
}

void MeshRenderer::set_transform(glm::mat4 view_proj) {
  shader.use();
  shader.setMatrix4("u_view_proj", view_proj);
}

void MeshRenderer::set_light_dir(const glm::vec3 &dir) {
  light_dir = glm::normalize(dir);
}

void MeshRenderer::set_ambient(float amb) {
  ambient = amb;
}

void MeshRenderer::ensure_ebo_capacity(size_t index_count) {
  size_t size_bytes = index_count * sizeof(unsigned int);

  if (index_buffer_size < size_bytes) {
    if (index_buffer_size == 0) {
      index_buffer_size = size_bytes;
    } else {
      while (index_buffer_size < size_bytes) {
        index_buffer_size *= 2;
      }
    }

    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, ebo);
    glBufferData(GL_ELEMENT_ARRAY_BUFFER, index_buffer_size, nullptr, GL_DYNAMIC_DRAW);
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, 0);
  }
}
