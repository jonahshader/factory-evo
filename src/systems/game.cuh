#pragma once

#include "resources.cuh"
#include "screens/screen.h"
#include "systems/screen_context.cuh"

#include <SDL3/SDL.h>

#include <memory>
#include <stack>
#include <string>

class Game : public ScreenContext {
public:
  Game(int width, int height, bool fullscreen, const std::string &title);
  ~Game();
  void run();
  [[nodiscard]] bool is_running() const;

  void handle_input(SDL_Event event);
  Resources &get_resources();

  void set_vsync(bool enabled) override;
  void set_framerate_limit(float fps) override;
  void set_fullscreen(bool enabled) override;
  void stop() override;

  void push_screen(std::unique_ptr<Screen> screen) override;
  void pop_screen() override;
  void change_screen(std::unique_ptr<Screen> screen) override;

  void set_relative_mouse_mode(bool enabled) override;

private:
  std::stack<std::unique_ptr<Screen>> screen_stack;
  std::unique_ptr<Resources> resources{};

  SDL_Window *window{nullptr};
  SDL_GLContext main_context{nullptr};

  bool running{true};
  bool vsync{true};
  bool fullscreen{false};
  float framerate_limit{0.0f}; // 0 = no limit

  // FPS tracking
  int frame_count{0};
  Uint64 fps_timer{0};

  void resize();
};
