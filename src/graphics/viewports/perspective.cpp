#include "perspective.h"

#include <glm/gtc/matrix_transform.hpp>
#include <glm/gtc/type_ptr.hpp>

PerspectiveViewport::PerspectiveViewport(float fov_degrees, float near_plane, float far_plane)
    : fov(fov_degrees), near_plane(near_plane), far_plane(far_plane) {}

void PerspectiveViewport::update(int screenWidth, int screenHeight) {
  last_screen_width = screenWidth;
  last_screen_height = screenHeight;
  aspect_ratio = screenWidth / (float)screenHeight;
  matrices_dirty = true;
}

glm::mat4 PerspectiveViewport::get_transform() const {
  if (matrices_dirty) {
    update_matrices();
  }
  return combined;
}

glm::mat4 PerspectiveViewport::get_view_matrix() const {
  if (matrices_dirty) {
    update_matrices();
  }
  return view_matrix;
}

glm::mat4 PerspectiveViewport::get_projection_matrix() const {
  if (matrices_dirty) {
    update_matrices();
  }
  return projection_matrix;
}

glm::vec3 PerspectiveViewport::get_camera_position() const {
  return position;
}

glm::vec3 PerspectiveViewport::get_camera_direction() const {
  return get_front_vector();
}

void PerspectiveViewport::handle_mouse_move(float xoffset, float yoffset) {
  yaw += xoffset * mouse_sensitivity;
  pitch += yoffset * mouse_sensitivity;

  // Clamp pitch to prevent gimbal lock
  if (pitch > 89.0f)
    pitch = 89.0f;
  if (pitch < -89.0f)
    pitch = -89.0f;

  matrices_dirty = true;
}

void PerspectiveViewport::handle_movement(float forward, float right, float up, float delta_time) {
  float velocity = move_speed * delta_time;

  glm::vec3 front = get_front_vector();
  glm::vec3 right_vec = get_right_vector();
  glm::vec3 up_vec = glm::vec3(0.0f, 1.0f, 0.0f);

  position += front * forward * velocity;
  position += right_vec * right * velocity;
  position += up_vec * up * velocity;

  matrices_dirty = true;
}

void PerspectiveViewport::update_matrices() const {
  // Calculate projection matrix
  projection_matrix = glm::perspective(glm::radians(fov), aspect_ratio, near_plane, far_plane);

  // Calculate view matrix
  glm::vec3 front = get_front_vector();
  glm::vec3 up_vec = glm::vec3(0.0f, 1.0f, 0.0f);
  view_matrix = glm::lookAt(position, position + front, up_vec);

  // Combine matrices
  combined = projection_matrix * view_matrix;

  matrices_dirty = false;
}

glm::vec3 PerspectiveViewport::get_front_vector() const {
  glm::vec3 front;
  front.x = cos(glm::radians(yaw)) * cos(glm::radians(pitch));
  front.y = sin(glm::radians(pitch));
  front.z = sin(glm::radians(yaw)) * cos(glm::radians(pitch));
  return glm::normalize(front);
}

glm::vec3 PerspectiveViewport::get_right_vector() const {
  glm::vec3 front = get_front_vector();
  glm::vec3 up_vec = glm::vec3(0.0f, 1.0f, 0.0f);
  return glm::normalize(glm::cross(front, up_vec));
}
