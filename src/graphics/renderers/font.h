#pragma once

#include "graphics/shader.h"

#include <string>
#include <unordered_map>
#include <vector>

#include <std-artery-font.h>
#include <stdio-serialization.h>

class FontRenderer {
public:
  enum class HAlign { LEFT, CENTER, RIGHT };
  enum class VAlign {
    TOP,
    CENTER,
    BOTTOM,
  };

  struct TextStyle {
    float size = 16.0f;
    glm::vec4 color = glm::vec4(1.0f, 1.0f, 1.0f, 1.0f);
    HAlign hAlign = HAlign::LEFT;
    VAlign vAlign = VAlign::BOTTOM;
    float lineSpacing = 1.2f;
  };

  struct TextBounds {
    float width;
    float height;
  };
  explicit FontRenderer(std::string path);
  ~FontRenderer();
  void begin();
  void end();
  void set_transform(glm::mat4 transform);

  // TextStyle-based API
  void add_text(float x, float y, const std::string &text, const TextStyle &style);

  // Convenience methods
  void add_text_centered(float x, float y, const std::string &text, const TextStyle &style);
  void add_text_fitted(float x, float y, float width, float height, const std::string &text,
                       const TextStyle &style);

  // Multi-line text support
  void add_multiline_text(float x, float y, const std::string &text, const TextStyle &style);

  // Measurement utilities
  float get_length(float size, std::string text) const;
  float get_height(float size) const;
  TextBounds measure_text(const std::string &text, const TextStyle &style) const;

  void render();

private:
  union KernPairID {
    struct {
      unsigned char first;
      unsigned char second;
    } parts;
    unsigned short key;
  };

  Shader shader;
  artery_font::StdArteryFont<float> font;
  std::vector<float> data;
  unsigned int vbo{};
  unsigned int vao{};
  unsigned int texture{};
  std::unordered_map<unsigned char, artery_font::Glyph<float>> glyph_lookup;
  std::unordered_map<unsigned short, artery_font::KernPair<float>> kern_pair_lookup;
  size_t reserved_capacity{1024};

  void add_char(unsigned char last_c, unsigned char c, float &x, float &y, float size,
                glm::vec4 color);
  void add_char(unsigned char c, float &x, float &y, float size, glm::vec4 color);
  void add_char(glm::vec2 pos_begin, glm::vec2 pos_end, glm::vec2 tex_pos_begin,
                glm::vec2 tex_pos_end, glm::vec4 color);
  void compute_glyph_geometry(const artery_font::Glyph<float> &glyph, float x, float y, float size,
                              glm::vec2 &pos_begin, glm::vec2 &pos_end, glm::vec2 &tx_begin,
                              glm::vec2 &tx_end) const;
  float compute_advance_amount(unsigned char last_c, unsigned char c, float size) const;
  float compute_advance_amount(unsigned char c, float size) const;
};
