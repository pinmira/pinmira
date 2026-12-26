// Small unit test helper. Works in the simulator and on a real board; results go to Serial.
// SPDX-License-Identifier: MIT
#pragma once
#include <Arduino.h>
namespace pinmira {
struct Test {
  const char *name; void (*body)(); Test *next;
  static Test *&first() { static Test *f = nullptr; return f; }
  static bool &failed() { static bool f = false; return f; }
  Test(const char *n, void (*b)()) : name(n), body(b), next(nullptr) {
    Test **p = &first();
    while (*p) p = &(*p)->next;
    *p = this;
  }
};
inline void fail(int line, const __FlashStringHelper *what) {
  Test::failed() = true;
  Serial.print(F("@F ")); Serial.print(line); Serial.print(' '); Serial.print(what);
}
template <class A, class B> void equal(const A &a, const B &b, int line, const __FlashStringHelper *what) {
  if (a == b) return;
  fail(line, what); Serial.print(F(" -> ")); Serial.print(a); Serial.print(F(" != ")); Serial.println(b);
}
inline void near(double a, double b, double tolerance, int line, const __FlashStringHelper *what) {
  double d = a > b ? a - b : b - a;
  if (d <= tolerance) return;
  fail(line, what); Serial.print(F(" -> ")); Serial.print(a, 4); Serial.print(F(" != ")); Serial.println(b, 4);
}
inline void run() {
  int ok = 0, bad = 0;
  for (Test *t = Test::first(); t; t = t->next) {
    Test::failed() = false;
    Serial.print(F("@T ")); Serial.println(t->name);
    unsigned long start = micros();
    t->body();
    unsigned long us = micros() - start;
    if (Test::failed()) bad++; else ok++;
    Serial.print(Test::failed() ? F("@N ") : F("@P ")); Serial.print(t->name); Serial.print(' '); Serial.println(us);
  }
  Serial.print(F("@E ")); Serial.print(ok); Serial.print(' '); Serial.println(bad);
  Serial.flush();
}
}
#define TEST(name) static void test_##name(); static pinmira::Test reg_##name(#name, test_##name); static void test_##name()
#define CHECK(x) do { if (!(x)) { pinmira::fail(__LINE__, F(#x)); Serial.println(); } } while (0)
#define CHECK_EQ(a, b) pinmira::equal((a), (b), __LINE__, F(#a " == " #b))
#define CHECK_NEAR(a, b, tolerance) pinmira::near((a), (b), (tolerance), __LINE__, F(#a " ~ " #b))
