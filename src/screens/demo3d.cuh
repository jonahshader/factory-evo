#pragma once

#include "graphics/viewports/perspective.h"
#include "graphics/viewports/extend.h"
#include "screen.h"

#include <chrono>
#include <unordered_set>

class Resources;
class ScreenContext;

class Demo3DScreen : public Screen {
public:
  Demo3DScreen() = default;
  ~Demo3DScreen() override = default;

  void show() override;
  void update(ScreenContext &ctx) override;
  void render(Resources &res) override;
  void resize(int width, int height) override;
  void hide() override;
  bool handle_input(SDL_Event event, ScreenContext &ctx) override;

private:
  PerspectiveViewport vp{67.0f, 0.1f, 100.0f};
  ExtendViewport hud_vp{720, 720};
  std::unordered_set<int> keys_pressed{};

  std::chrono::high_resolution_clock::time_point last_time;
  float delta_time{0.0f};

  // Mouse look state
  bool mouse_captured{false};
  float last_mouse_x{0.0f};
  float last_mouse_y{0.0f};
  bool first_mouse{true};
};
