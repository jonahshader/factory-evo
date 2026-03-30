#include "game.cuh"

#ifdef _WIN32
#include <windows.h>
#endif

#include "glad/glad.h"

#include <SDL3/SDL.h>

#include <iostream>

static void sdl_die(const char *message) {
  fprintf(stderr, "%s: %s\n", message, SDL_GetError());
  exit(2);
}

Game::Game(int width, int height, bool fullscreen, const std::string &title) {
#ifdef _WIN32
  // Set DPI awareness for windows
  std::cout << "Enabling Process DPI awareness for Windows" << std::endl;
  SetProcessDPIAware();
#endif
  // Initialize SDL
  if (!SDL_Init(SDL_INIT_VIDEO))
    sdl_die("Couldn't initialize SDL");
  atexit(SDL_Quit);
  SDL_GL_LoadLibrary(nullptr); // Default OpenGL is fine.

  // Request an OpenGL 4.6 context (should be core)
  SDL_GL_SetAttribute(SDL_GL_ACCELERATED_VISUAL, 1);
  SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 4);
  SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 6);

  // Also request a depth buffer
  SDL_GL_SetAttribute(SDL_GL_DOUBLEBUFFER, 1);
  SDL_GL_SetAttribute(SDL_GL_DEPTH_SIZE, 24);

  SDL_WindowFlags flags = SDL_WINDOW_OPENGL | SDL_WINDOW_HIGH_PIXEL_DENSITY;
  flags = (SDL_WindowFlags)(flags | (fullscreen ? SDL_WINDOW_FULLSCREEN : SDL_WINDOW_RESIZABLE));
  int w = fullscreen ? 0 : width;
  int h = fullscreen ? 0 : height;
  window = SDL_CreateWindow(title.c_str(), w, h, flags);

  if (window == nullptr)
    sdl_die("Couldn't set video mode");

  main_context = SDL_GL_CreateContext(window);
  if (main_context == nullptr)
    sdl_die("Failed to create OpenGL context");

  // Check OpenGL properties
  printf("OpenGL loaded\n");
  gladLoadGLLoader((GLADloadproc)SDL_GL_GetProcAddress);
  printf("Vendor:   %s\n", glGetString(GL_VENDOR));
  printf("Renderer: %s\n", glGetString(GL_RENDERER));
  printf("Version:  %s\n", glGetString(GL_VERSION));

  // Use v-sync
  SDL_GL_SetSwapInterval(vsync ? 1 : 0);

  // Disable depth test, face culling.
  glDisable(GL_DEPTH_TEST);
  glDisable(GL_CULL_FACE);
  glEnable(GL_BLEND);
  glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

  SDL_GetWindowSizeInPixels(window, &w, &h);
  glViewport(0, 0, w, h);
  glClearColor(0.0f, 0.0f, 0.0f, 1.0f);

  // After init, create resources
  resources = std::make_unique<Resources>();
}

Game::~Game() {
  SDL_GL_DestroyContext(main_context);
  SDL_DestroyWindow(window);
  SDL_Quit();
}

void Game::run() {
  SDL_Event event;
  Uint64 last_frame_time = SDL_GetTicks();
  fps_timer = last_frame_time;
  frame_count = 0;
  while (running) {
    while (SDL_PollEvent(&event)) {
      // TODO: if I do imgui, I need to handle it here
      handle_input(event);

      // handle quit and resize events
      if (event.type == SDL_EVENT_QUIT) {
        stop();
      } else if (event.type == SDL_EVENT_WINDOW_RESIZED) {
        // Instead of using event.window.data1/data2, get the drawable size:
        int drawableW, drawableH;
        SDL_GetWindowSizeInPixels(window, &drawableW, &drawableH);
        std::cout << "Window resized to " << event.window.data1 << "x" << event.window.data2
                  << std::endl;
        std::cout << "Drawable size: " << drawableW << "x" << drawableH << std::endl;
        resize();
        glViewport(0, 0, drawableW, drawableH);
      }
    }

    if (!screen_stack.empty()) {
      auto &top = screen_stack.top();
      // TODO: it would be cool if I could continue to go down the stack if the top screen is
      // semi-transparent. this would make popups easier to implement.
      top->update(*this);
      top->render(*resources);
    }

    SDL_GL_SwapWindow(window);

    // FPS tracking
    frame_count++;
    Uint64 current_time = SDL_GetTicks();
    if (current_time - fps_timer >= 1000) { // 1 second elapsed
      float avg_fps = frame_count * 1000.0f / (current_time - fps_timer);
      printf("Average FPS: %.1f\n", avg_fps);
      frame_count = 0;
      fps_timer = current_time;
    }

    // Apply framerate limiting when vsync is disabled
    if (!vsync && framerate_limit > 0.0f) {
      float target_frame_time = 1000.0f / framerate_limit;
      float elapsed = static_cast<float>(current_time - last_frame_time);
      if (elapsed < target_frame_time) {
        SDL_Delay(static_cast<Uint32>(target_frame_time - elapsed));
      }
    }
    last_frame_time = SDL_GetTicks();
  }
}

void Game::resize() {
  if (!screen_stack.empty()) {
    int width, height;
    SDL_GetWindowSizeInPixels(window, &width, &height);
    screen_stack.top()->resize(width, height);
  }
}

void Game::push_screen(std::unique_ptr<Screen> screen) {
  if (!screen_stack.empty()) {
    screen_stack.top()->hide();
  }
  screen_stack.push(std::move(screen));
  screen_stack.top()->show();
  resize();
}

void Game::pop_screen() {
  if (!screen_stack.empty()) {
    screen_stack.top()->hide();
    screen_stack.pop();
    if (!screen_stack.empty()) {
      screen_stack.top()->show();
    }
    resize();
  }
}

void Game::change_screen(std::unique_ptr<Screen> screen) {
  if (!screen_stack.empty()) {
    screen_stack.top()->hide();
    screen_stack.pop();
  }
  screen_stack.push(std::move(screen));
  screen_stack.top()->show();
  resize();
}

Resources &Game::get_resources() {
  return *resources.get();
}

bool Game::is_running() const {
  return running;
}

void Game::stop() {
  running = false;
}

void Game::handle_input(SDL_Event event) {
  if (!screen_stack.empty())
    screen_stack.top()->handle_input(event, *this);
}

void Game::set_vsync(bool enabled) {
  vsync = enabled;
  SDL_GL_SetSwapInterval(vsync ? 1 : 0);
}

void Game::set_framerate_limit(float fps) {
  framerate_limit = fps;
}

void Game::set_fullscreen(bool enabled) {
  fullscreen = enabled;
  SDL_SetWindowFullscreen(window, enabled);
}

void Game::set_relative_mouse_mode(bool enabled) {
  SDL_SetWindowRelativeMouseMode(window, enabled);
}
