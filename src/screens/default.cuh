#pragma once

#include "graphics/viewports/extend.h"
#include "screen.h"

#include <chrono>
#include <unordered_set>

class Resources;
class ScreenContext;

class DefaultScreen : public Screen {
public:
  DefaultScreen() = default;
  ~DefaultScreen() override = default;

  virtual void show() override;
  virtual void update(ScreenContext &ctx) override;
  virtual void render(Resources &res) override;
  virtual void resize(int width, int height) override;
  virtual void hide() override;
  virtual bool handle_input(SDL_Event event, ScreenContext &ctx) override;

protected:
  ExtendViewport vp{720, 720};
  ExtendViewport hud_vp{720, 720};
  std::unordered_set<int> keys_pressed{};

  std::chrono::high_resolution_clock::time_point last_time;

  void render_start(Resources &res);
  void render_end(Resources &res);
};
