#include "demo3d.cuh"
#include "graphics/renderers/mesh3d.cuh"
#include "systems/resources.cuh"
#include "systems/screen_context.cuh"

#include <glad/glad.h>

#include <SDL3/SDL.h>

void Demo3DScreen::show() {
  last_time = std::chrono::high_resolution_clock::now();

  // Set initial camera position
  vp.position = glm::vec3(0.0f, 5.0f, 10.0f);
  vp.yaw = -90.0f;
  vp.pitch = -20.0f;
}

void Demo3DScreen::update(ScreenContext &ctx) {
  // Calculate delta time
  auto now = std::chrono::high_resolution_clock::now();
  delta_time = std::chrono::duration_cast<std::chrono::duration<float>>(now - last_time).count();
  last_time = now;

  // FPS camera movement (WASD + Space/Shift for up/down)
  float forward = 0.0f;
  float right = 0.0f;
  float up = 0.0f;

  if (keys_pressed.contains(SDLK_W))
    forward = 1.0f;
  if (keys_pressed.contains(SDLK_S))
    forward = -1.0f;
  if (keys_pressed.contains(SDLK_D))
    right = 1.0f;
  if (keys_pressed.contains(SDLK_A))
    right = -1.0f;
  if (keys_pressed.contains(SDLK_SPACE))
    up = 1.0f;
  if (keys_pressed.contains(SDLK_LSHIFT))
    up = -1.0f;

  vp.handle_movement(forward, right, up, delta_time);
}

void Demo3DScreen::render(Resources &res) {
  // Enable depth testing for 3D
  glEnable(GL_DEPTH_TEST);

  // Clear screen and depth buffer
  glClearColor(0.2f, 0.3f, 0.4f, 1.0f);
  glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);

  // Update viewport with current screen size
  // (This ensures matrices are up to date)

  // Setup 3D rendering
  res.mesh3d.set_transform(vp.get_transform());
  res.mesh3d.begin();

  // Draw a ground plane
  res.mesh3d.add_ground_plane(glm::vec3(0.0f, 0.0f, 0.0f), 20.0f, glm::vec3(0.3f, 0.5f, 0.3f));

  // Draw some boxes
  for (int x = -2; x <= 2; x++) {
    for (int z = -2; z <= 2; z++) {
      if (x == 0 && z == 0)
        continue; // Skip center

      float height = 1.0f + (float)(abs(x) + abs(z)) * 0.5f;
      glm::vec3 pos(x * 3.0f, height * 0.5f, z * 3.0f);
      glm::vec3 size(1.0f, height, 1.0f);

      // Color based on position
      float r = 0.5f + x * 0.1f;
      float g = 0.5f;
      float b = 0.5f + z * 0.1f;
      glm::vec3 color(r, g, b);

      res.mesh3d.add_box(pos, size, color);
    }
  }

  // Draw a tall box at origin as reference
  res.mesh3d.add_box(glm::vec3(0.0f, 2.5f, 0.0f), glm::vec3(1.0f, 5.0f, 1.0f),
                     glm::vec3(1.0f, 0.3f, 0.3f));

  res.mesh3d.end();
  res.mesh3d.render();

  // Disable depth testing for 2D HUD
  glDisable(GL_DEPTH_TEST);

  // Draw HUD
  res.main_font.set_transform(hud_vp.get_transform());
  res.main_font.begin();

  auto left = hud_vp.get_left();
  auto bottom = hud_vp.get_bottom();
  auto top = hud_vp.get_top();

  FontRenderer::TextStyle statsStyle{
      .size = 16,
      .color = glm::vec4(1.0f, 1.0f, 1.0f, 1.0f),
  };

  FontRenderer::TextStyle instructionsStyle{
      .size = 16,
      .color = glm::vec4(0.8f, 0.8f, 0.8f, 1.0f),
  };

  res.main_font.add_text(left + 20.0f, bottom + 60.0f,
                         "dt: " + std::to_string(delta_time) + "s", statsStyle);
  res.main_font.add_text(left + 20.0f, bottom + 30.0f,
                         "fps: " + std::to_string(1.0f / delta_time), statsStyle);
  res.main_font.add_text(left + 20.0f, bottom + 0.0f,
                         "pos: (" + std::to_string((int)vp.position.x) + ", " +
                             std::to_string((int)vp.position.y) + ", " +
                             std::to_string((int)vp.position.z) + ")",
                         statsStyle);

  // Instructions at top
  auto top_y = top - 30.0f;
  res.main_font.add_text(left + 20.0f, top_y, "WASD: Move | Space/Shift: Up/Down",
                         instructionsStyle);
  res.main_font.add_text(left + 20.0f, top_y - 30.0f, "Right-Click + Drag: Look Around",
                         instructionsStyle);
  res.main_font.add_text(left + 20.0f, top_y - 60.0f, "ESC: Quit", instructionsStyle);

  res.main_font.end();
  res.main_font.render();
}

void Demo3DScreen::resize(int width, int height) {
  vp.update(width, height);
  hud_vp.update(width, height);
}

void Demo3DScreen::hide() {}

bool Demo3DScreen::handle_input(SDL_Event event, ScreenContext &ctx) {
  if (event.type == SDL_EVENT_KEY_DOWN) {
    keys_pressed.insert(event.key.key);
    if (event.key.key == SDLK_ESCAPE) {
      ctx.stop();
      return true;
    }
  } else if (event.type == SDL_EVENT_KEY_UP) {
    keys_pressed.erase(event.key.key);
  } else if (event.type == SDL_EVENT_MOUSE_BUTTON_DOWN) {
    if (event.button.button == SDL_BUTTON_RIGHT) {
      mouse_captured = true;
      first_mouse = true;
      ctx.set_relative_mouse_mode(true);
      return true;
    }
  } else if (event.type == SDL_EVENT_MOUSE_BUTTON_UP) {
    if (event.button.button == SDL_BUTTON_RIGHT) {
      mouse_captured = false;
      ctx.set_relative_mouse_mode(false);
      return true;
    }
  } else if (event.type == SDL_EVENT_MOUSE_MOTION) {
    if (mouse_captured) {
      float xoffset = event.motion.xrel;
      float yoffset = -event.motion.yrel; // Reversed: y-coordinates go from bottom to top

      vp.handle_mouse_move(xoffset, yoffset);
      return true;
    }
  }

  return false;
}
