#include "screens/demo.cuh"
#include "screens/demo3d.cuh"
#include "systems/game.cuh"

#include <iostream>
#include <string>

const std::string TITLE = "CMake SDL2 OpenGL CUDA";

int main(int argc, char *argv[]) {
  std::cout << TITLE << std::endl;
  // Determine if we are running headless
  bool headless = false;
  bool use_3d = false;
  for (int i = 1; i < argc; i++) {
    if (std::string(argv[i]) == "--headless") {
      headless = true;
    } else if (std::string(argv[i]) == "--3d") {
      use_3d = true;
    }
  }
  std::cout << "Running " << (headless ? "headless" : "with graphics") << std::endl;

  if (!headless) {
    // Run with a window
    Game game(800, 600, false, TITLE);
    if (use_3d) {
      game.push_screen(std::make_unique<Demo3DScreen>());
    } else {
      game.push_screen(std::make_unique<DemoScreen>());
    }
    game.run();
  }

  return 0;
}
