#include "font.h"

#include "lodepng.h"

#include <glad/glad.h>

#include <algorithm>
#include <iostream>

FontRenderer::FontRenderer(std::string path) : shader("shaders/text.vert", "shaders/text.frag") {
  // load font
  FILE *const font_file = fopen(path.c_str(), "rb");
  if (font_file == nullptr) {
    std::cerr << "ERROR: Couldn't open font file: " << path << std::endl;
    exit(1);
  }

  if (!artery_font::read(font, font_file)) {
    std::cerr << "ERROR: Couldn't read artery font from: " << path << std::endl;
    exit(1);
  }
  fclose(font_file);

  // create vao, vbo, texture
  glGenVertexArrays(1, &vao);
  glGenBuffers(1, &vbo);

  // buffer nothin into vbo
  glBindBuffer(GL_ARRAY_BUFFER, vbo);
  glBufferData(GL_ARRAY_BUFFER, 0, nullptr, GL_STATIC_DRAW);

  // buffer texture
  glGenTextures(1, &texture);
  glBindTexture(GL_TEXTURE_2D, texture);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
  auto &image = font.images[0];

  std::vector<unsigned char> png;
  for (size_t i = 0; i < image.data.length(); i++) {
    png.emplace_back(image.data[i]);
  }

  std::vector<unsigned char> out;
  unsigned int w, h;
  lodepng::decode(out, w, h, png);

  glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, image.width, image.height, 0, GL_RGBA, GL_UNSIGNED_BYTE,
               out.data()); // no idea if this will work

  glBindVertexArray(vao);
  // define vertex attrib pointers for vbo
  // x, y, tx, ty, r, g, b, a
  GLsizei s = 8 * sizeof(float);
  // x, y
  glVertexAttribPointer(0, 2, GL_FLOAT, false, s, (void *)(0 * sizeof(float)));
  // tx, ty
  glVertexAttribPointer(1, 2, GL_FLOAT, false, s, (void *)(2 * sizeof(float)));
  // r, g, b, a
  glVertexAttribPointer(2, 4, GL_FLOAT, false, s, (void *)(4 * sizeof(float)));

  glEnableVertexAttribArray(0);
  glEnableVertexAttribArray(1);
  glEnableVertexAttribArray(2);

  glBindBuffer(GL_ARRAY_BUFFER, 0); // unbind
  glBindTexture(GL_TEXTURE_2D, 0);
  glBindVertexArray(0); // unbind

  // populate maps
  for (size_t i = 0; i < font.variants[0].glyphs.length(); i++) {
    auto glyph = font.variants[0].glyphs[i];
    glyph_lookup[glyph.codepoint] = glyph;
  }
  for (size_t i = 0; i < font.variants[0].kernPairs.length(); i++) {
    auto kern_pair = font.variants[0].kernPairs[i];
    KernPairID kpi{};
    kpi.parts.first = kern_pair.codepoint1;
    kpi.parts.second = kern_pair.codepoint2;
    kern_pair_lookup[kpi.key] = kern_pair;
  }

  // Set shader uniform once (doesn't change)
  shader.use();
  shader.setInt("msdf", 0);
}

void FontRenderer::begin() {
  data.clear();
  // Pre-allocate capacity to avoid reallocations
  // Each character uses 48 floats (6 vertices * 8 floats per vertex)
  if (data.capacity() < reserved_capacity) {
    data.reserve(reserved_capacity);
  }
}

void FontRenderer::end() {
  glBindVertexArray(vao);
  glBindBuffer(GL_ARRAY_BUFFER, vbo);
  glBufferData(GL_ARRAY_BUFFER, data.size() * sizeof(data[0]), data.data(), GL_STREAM_DRAW);
  glBindBuffer(GL_ARRAY_BUFFER, 0); // unbind
  glBindVertexArray(0);
}


void FontRenderer::render() {
  shader.use();
  glActiveTexture(GL_TEXTURE0);
  glBindTexture(GL_TEXTURE_2D, texture);
  glBindVertexArray(vao);
  glDrawArrays(GL_TRIANGLES, 0, data.size());
}

FontRenderer::~FontRenderer() {
  glDeleteVertexArrays(1, &vao);
  glDeleteBuffers(1, &vbo);
  glDeleteTextures(1, &texture);
}

void FontRenderer::add_char(glm::vec2 pos_begin, glm::vec2 pos_end, glm::vec2 tex_pos_begin,
                            glm::vec2 tex_pos_end, glm::vec4 color) {
  // x y
  data.emplace_back(pos_begin.x);
  data.emplace_back(pos_begin.y);
  // tx ty
  data.emplace_back(tex_pos_begin.x);
  data.emplace_back(tex_pos_begin.y);
  // rgb
  data.emplace_back(color.r);
  data.emplace_back(color.g);
  data.emplace_back(color.b);
  data.emplace_back(color.a);

  // x y
  data.emplace_back(pos_end.x);
  data.emplace_back(pos_begin.y);
  // tx ty
  data.emplace_back(tex_pos_end.x);
  data.emplace_back(tex_pos_begin.y);
  // rgb
  data.emplace_back(color.r);
  data.emplace_back(color.g);
  data.emplace_back(color.b);
  data.emplace_back(color.a);

  // x y
  data.emplace_back(pos_end.x);
  data.emplace_back(pos_end.y);
  // tx ty
  data.emplace_back(tex_pos_end.x);
  data.emplace_back(tex_pos_end.y);
  // rgb
  data.emplace_back(color.r);
  data.emplace_back(color.g);
  data.emplace_back(color.b);
  data.emplace_back(color.a);

  // x y
  data.emplace_back(pos_end.x);
  data.emplace_back(pos_end.y);
  // tx ty
  data.emplace_back(tex_pos_end.x);
  data.emplace_back(tex_pos_end.y);
  // rgb
  data.emplace_back(color.r);
  data.emplace_back(color.g);
  data.emplace_back(color.b);
  data.emplace_back(color.a);

  // x y
  data.emplace_back(pos_begin.x);
  data.emplace_back(pos_end.y);
  // tx ty
  data.emplace_back(tex_pos_begin.x);
  data.emplace_back(tex_pos_end.y);
  // rgb
  data.emplace_back(color.r);
  data.emplace_back(color.g);
  data.emplace_back(color.b);
  data.emplace_back(color.a);

  // x y
  data.emplace_back(pos_begin.x);
  data.emplace_back(pos_begin.y);
  // tx ty
  data.emplace_back(tex_pos_begin.x);
  data.emplace_back(tex_pos_begin.y);
  // rgb
  data.emplace_back(color.r);
  data.emplace_back(color.g);
  data.emplace_back(color.b);
  data.emplace_back(color.a);
}

void FontRenderer::compute_glyph_geometry(const artery_font::Glyph<float> &glyph, float x, float y,
                                          float size, glm::vec2 &pos_begin, glm::vec2 &pos_end,
                                          glm::vec2 &tx_begin, glm::vec2 &tx_end) const {
  pos_begin.x = x + glyph.planeBounds.l * size;
  pos_begin.y = y + glyph.planeBounds.b * size;
  pos_end.x = x + glyph.planeBounds.r * size;
  pos_end.y = y + glyph.planeBounds.t * size;
  tx_begin.x = glyph.imageBounds.l / (float)font.images[0].width;
  tx_begin.y = 1 - glyph.imageBounds.b / (float)font.images[0].height;
  tx_end.x = glyph.imageBounds.r / (float)font.images[0].width;
  tx_end.y = 1 - glyph.imageBounds.t / (float)font.images[0].height;
}

void FontRenderer::add_char(unsigned char last_c, unsigned char c, float &x, float &y, float size,
                            glm::vec4 color) {
  if (glyph_lookup.find(c) == glyph_lookup.end()) {
    return;
  }
  auto &glyph = glyph_lookup[c];
  glm::vec2 pos_begin, pos_end, tx_begin, tx_end;

  compute_glyph_geometry(glyph, x, y, size, pos_begin, pos_end, tx_begin, tx_end);

  KernPairID id{};
  id.parts.first = last_c;
  id.parts.second = c;

  if (kern_pair_lookup.find(id.key) != kern_pair_lookup.end()) {
    auto &kern_pair = kern_pair_lookup[id.key];
    pos_begin.x += kern_pair.advance.h * size;
    pos_begin.y += kern_pair.advance.v * size;
    pos_end.x += kern_pair.advance.h * size;
    pos_end.y += kern_pair.advance.v * size;
    x += kern_pair.advance.h * size;
    y += kern_pair.advance.v * size;
  }

  x += glyph.advance.h * size;
  y += glyph.advance.v * size;

  add_char(pos_begin, pos_end, tx_begin, tx_end, color);
}

float FontRenderer::compute_advance_amount(unsigned char last_c, unsigned char c, float size) const {
  auto glyph_it = glyph_lookup.find(c);
  if (glyph_it == glyph_lookup.end()) {
    return 0.0f;
  }
  const auto &glyph = glyph_it->second;
  KernPairID id{};
  id.parts.first = last_c;
  id.parts.second = c;

  float length = 0;
  auto kern_it = kern_pair_lookup.find(id.key);
  if (kern_it != kern_pair_lookup.end()) {
    const auto &kern_pair = kern_it->second;
    length = kern_pair.advance.h * size;
  }
  return length + glyph.advance.h * size;
}

float FontRenderer::compute_advance_amount(unsigned char c, float size) const {
  auto glyph_it = glyph_lookup.find(c);
  if (glyph_it == glyph_lookup.end()) {
    return 0.0f;
  }
  const auto &glyph = glyph_it->second;
  return glyph.advance.h * size;
}

void FontRenderer::add_char(unsigned char c, float &x, float &y, float size, glm::vec4 color) {
  if (glyph_lookup.find(c) == glyph_lookup.end()) {
    return;
  }
  auto &glyph = glyph_lookup[c];
  glm::vec2 pos_begin, pos_end, tx_begin, tx_end;

  compute_glyph_geometry(glyph, x, y, size, pos_begin, pos_end, tx_begin, tx_end);

  x += glyph.advance.h * size;
  y += glyph.advance.v * size;

  add_char(pos_begin, pos_end, tx_begin, tx_end, color);
}

void FontRenderer::set_transform(glm::mat4 transform) {
  shader.use();
  shader.setMatrix4("transform", transform);
}

float FontRenderer::get_length(float size, std::string text) const {
  if (text.empty()) {
    return 0.0f;
  }
  auto last_char = text[0];
  float length = compute_advance_amount(last_char, size);
  for (size_t i = 1; i < text.length(); i++) {
    auto next_char = text[i];
    length += compute_advance_amount(last_char, next_char, size);
    last_char = next_char;
  }
  return length;
}

float FontRenderer::get_height(float size) const {
  auto &metrics = font.variants[0].metrics;
  return (metrics.ascender - metrics.descender) * size;
}

// TextStyle-based API
void FontRenderer::add_text(float x, float y, const std::string &text, const TextStyle &style) {
  if (text.empty()) {
    return;
  }

  float adjusted_x = x;
  float adjusted_y = y;
  float text_width = get_length(style.size, text);
  float height = get_height(style.size);

  // Apply horizontal alignment
  switch (style.hAlign) {
    case HAlign::LEFT:
      // x is already correct
      break;
    case HAlign::CENTER:
      adjusted_x = x - text_width / 2;
      break;
    case HAlign::RIGHT:
      adjusted_x = x - text_width;
      break;
  }

  // Apply vertical alignment
  switch (style.vAlign) {
    case VAlign::TOP:
      adjusted_y = y - height;
      break;
    case VAlign::CENTER:
      adjusted_y = y - height / 2;
      break;
    case VAlign::BOTTOM:
      // No adjustment needed, text baseline is at y
      break;
  }

  // Render the text
  auto last_char = text[0];
  add_char(last_char, adjusted_x, adjusted_y, style.size, style.color);
  for (size_t i = 1; i < text.length(); i++) {
    auto next_char = text[i];
    add_char(last_char, next_char, adjusted_x, adjusted_y, style.size, style.color);
    last_char = next_char;
  }
}

void FontRenderer::add_text_centered(float x, float y, const std::string &text,
                                      const TextStyle &style) {
  TextStyle centered_style = style;
  centered_style.hAlign = HAlign::CENTER;
  centered_style.vAlign = VAlign::CENTER;
  add_text(x, y, text, centered_style);
}

void FontRenderer::add_text_fitted(float x, float y, float width, float height,
                                    const std::string &text, const TextStyle &style) {
  // Calculate size to fit width
  float text_length = get_length(1.0f, text);
  float size_for_width = width / text_length;

  // Calculate size to fit height
  float text_height = get_height(1.0f);
  float size_for_height = height / text_height;

  // Use the smaller size to fit both constraints
  float fitted_size = std::min(size_for_width, size_for_height);

  TextStyle fitted_style = style;
  fitted_style.size = fitted_size;
  add_text(x, y, text, fitted_style);
}

FontRenderer::TextBounds FontRenderer::measure_text(const std::string &text,
                                                     const TextStyle &style) const {
  return {get_length(style.size, text), get_height(style.size)};
}

void FontRenderer::add_multiline_text(float x, float y, const std::string &text,
                                       const TextStyle &style) {
  float line_height = get_height(style.size) * style.lineSpacing;
  float current_y = y;

  // Split text by newlines
  size_t start = 0;
  size_t end = text.find('\n');

  while (end != std::string::npos) {
    std::string line = text.substr(start, end - start);
    add_text(x, current_y, line, style);
    current_y += line_height;
    start = end + 1;
    end = text.find('\n', start);
  }

  // Add the last line (or the only line if no newlines)
  std::string last_line = text.substr(start);
  if (!last_line.empty()) {
    add_text(x, current_y, last_line, style);
  }
}
