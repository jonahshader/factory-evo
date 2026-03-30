#pragma once

#include "glm/glm.hpp"

class PerspectiveViewport {
public:
  PerspectiveViewport(float fov_degrees = 67.0f, float near_plane = 0.1f, float far_plane = 100.0f);
  void update(int screenWidth, int screenHeight);
  glm::mat4 get_transform() const;
  glm::mat4 get_view_matrix() const;
  glm::mat4 get_projection_matrix() const;

  [[nodiscard]] glm::vec3 get_camera_position() const;
  [[nodiscard]] glm::vec3 get_camera_direction() const;

  // FPS camera state (public for direct manipulation)
  glm::vec3 position{0.0f, 0.0f, 10.0f};
  float yaw{-90.0f};   // Horizontal rotation (degrees), -90 = looking down -Z
  float pitch{0.0f};   // Vertical rotation (degrees)
  float move_speed{5.0f};
  float mouse_sensitivity{0.1f};

  // FPS camera controls
  void handle_mouse_move(float xoffset, float yoffset);
  void handle_movement(float forward, float right, float up, float delta_time);

private:
  float fov, near_plane, far_plane;
  float aspect_ratio{1.0f};
  int last_screen_width{}, last_screen_height{};
  mutable glm::mat4 view_matrix{};
  mutable glm::mat4 projection_matrix{};
  mutable glm::mat4 combined{};
  mutable bool matrices_dirty{true};

  void update_matrices() const;
  glm::vec3 get_front_vector() const;
  glm::vec3 get_right_vector() const;
};
