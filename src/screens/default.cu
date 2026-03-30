#include "default.cuh"
#include "glad/glad.h"
#include "systems/resources.cuh"
#include "systems/screen_context.cuh"

#include <chrono>

void DefaultScreen::show() {
  last_time = std::chrono::high_resolution_clock::now();
}

void DefaultScreen::update(ScreenContext &ctx) {}

void DefaultScreen::render(Resources &res) {
  render_start(res);
  render_end(res);
}

void DefaultScreen::resize(int width, int height) {
  vp.update(width, height);
  hud_vp.update(width, height);
}

void DefaultScreen::hide() {}

bool DefaultScreen::handle_input(SDL_Event event, ScreenContext &ctx) {
  if (event.type == SDL_EVENT_KEY_DOWN) {
    keys_pressed.insert(event.key.key);
    switch (event.key.key) {
      case SDLK_ESCAPE:
        ctx.stop();
        return true;
      default:
        break;
    }
  } else if (event.type == SDL_EVENT_KEY_UP) {
    keys_pressed.erase(event.key.key);
  } else if (event.type == SDL_EVENT_MOUSE_WHEEL) {
    vp.handle_scroll((float)event.wheel.y);
    return true;
  } else if (event.type == SDL_EVENT_MOUSE_MOTION) {
    if (event.motion.state & SDL_BUTTON_MMASK) {
      vp.handle_pan((float)event.motion.xrel, (float)event.motion.yrel);
      return true;
    }
  }

  return false;
}

void DefaultScreen::render_start(Resources &res) {
  // clear screen
  glClearColor(0.0f, 0.0f, 0.0f, 1.0f);
  glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);

  // pan with keyboard
  constexpr float PAN_SPEED = 10.0f;
  constexpr float ZOOM_SPEED = 1.0f / 20.0f;
  if (keys_pressed.contains(SDLK_W)) {
    vp.handle_pan(0.0f, PAN_SPEED);
  }
  if (keys_pressed.contains(SDLK_S)) {
    vp.handle_pan(0.0f, -PAN_SPEED);
  }
  if (keys_pressed.contains(SDLK_A)) {
    vp.handle_pan(PAN_SPEED, 0.0f);
  }
  if (keys_pressed.contains(SDLK_D)) {
    vp.handle_pan(-PAN_SPEED, 0.0f);
  }
  if (keys_pressed.contains(SDLK_Q)) {
    vp.handle_scroll(-ZOOM_SPEED);
  }
  if (keys_pressed.contains(SDLK_E)) {
    vp.handle_scroll(ZOOM_SPEED);
  }

  // setup shaders for rendering
  res.set_transform(vp.get_transform());
  res.main_font.set_transform(hud_vp.get_transform());
  res.begin();
}

void DefaultScreen::render_end(Resources &res) {
  auto &regular = res.main_font;

  auto now = std::chrono::high_resolution_clock::now();
  float dt = std::chrono::duration_cast<std::chrono::duration<float>>(now - last_time).count();
  auto left = hud_vp.get_left();
  auto bottom = hud_vp.get_bottom();

  // Define HUD text style
  FontRenderer::TextStyle hudStyle{
      .size = 16,
      .color = glm::vec4(0.5f, 0.5f, 0.5f, 1.0f),
      .hAlign = FontRenderer::HAlign::RIGHT,
  };

  regular.add_text(left, bottom + 30.0f, "dt: " + std::to_string(dt) + "s", hudStyle);
  regular.add_text(left, bottom + 0.0f, "fps: " + std::to_string(1.0f / dt), hudStyle);
  last_time = now;

  // finish rendering
  res.end();
  res.render();
}
