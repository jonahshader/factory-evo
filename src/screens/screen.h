#pragma once

#include <SDL3/SDL.h>

class Resources;
class ScreenContext;

class Screen {
public:
  virtual void show() = 0; // called when screen becomes the current screen
  virtual void update(ScreenContext &ctx) = 0;
  virtual void render(Resources &res) = 0;
  virtual void resize(int width, int height) = 0;
  virtual void hide() = 0; // called when screen is no longer the current screen
  virtual bool handle_input(SDL_Event event, ScreenContext &ctx) = 0;

  virtual ~Screen() = default;
};
