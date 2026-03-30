#pragma once

#include "default.cuh"

class DemoScreen : public DefaultScreen {
public:
  DemoScreen() = default;

  void render(Resources &res) override;
  void update(ScreenContext &ctx) override;
  bool handle_input(SDL_Event event, ScreenContext &ctx) override;

private:
  bool show_circles = true;
  bool show_rects = true;
  bool show_simple_rects = true;
  bool show_lines = true;
  bool show_labels = true;
  bool show_cuda_demo = true;

  float animation_time = 0.0f;
};
