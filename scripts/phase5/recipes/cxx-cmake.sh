#!/bin/sh
# SPDX-License-Identifier: 0BSD
# Multi-target C++20 shared-library + executable + exception-unwinding ctest
# verification recipe exercising cmake + samurai + clang++ + lld + libc++ + libunwind.
# shellcheck disable=SC2034
src=synthetic
dir=cxx-cmake
phases="prepare configure build check install"

prepare() {
	cat >CMakeLists.txt <<'EOF'
cmake_minimum_required(VERSION 3.25)
project(curve_cxx_stress LANGUAGES C CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
enable_testing()

add_library(curvemath SHARED curvemath.cpp)
set_target_properties(curvemath PROPERTIES VERSION 1.0 SOVERSION 1)

add_executable(curvecalc main.cpp)
target_link_libraries(curvecalc PRIVATE curvemath)

add_test(NAME calc_ok COMMAND curvecalc 21 21)
add_test(NAME calc_unwind COMMAND curvecalc 10 -10)
EOF
	cat >curvemath.hpp <<'EOF'
#pragma once
#include <string>
long checked_sum_nonzero(long a, long b);
std::string describe_sum(long a, long b);
EOF
	cat >curvemath.cpp <<'EOF'
#include "curvemath.hpp"
#include <stdexcept>
#include <vector>
long checked_sum_nonzero(long a, long b) {
	std::vector<long> items{a, b};
	long s = items[0] + items[1];
	if (s == 0) {
		throw std::domain_error("zero-sum");
	}
	return s;
}
std::string describe_sum(long a, long b) {
	return "sum=" + std::to_string(checked_sum_nonzero(a, b));
}
EOF
	cat >main.cpp <<'EOF'
#include "curvemath.hpp"
#include <cstdlib>
#include <iostream>
#include <stdexcept>
int main(int argc, char **argv) {
	if (argc != 3) return 2;
	long a = std::strtol(argv[1], nullptr, 10);
	long b = std::strtol(argv[2], nullptr, 10);
	try {
		std::cout << describe_sum(a, b) << "\n";
		return 0;
	} catch (const std::domain_error &e) {
		std::cout << "caught:" << e.what() << "\n";
		return (a + b == 0) ? 0 : 1;
	}
}
EOF
	cat >>CMakeLists.txt <<'EOF'
install(TARGETS curvemath curvecalc LIBRARY DESTINATION lib RUNTIME DESTINATION bin)
install(FILES curvemath.hpp DESTINATION include)
EOF
}
configure() {
	cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_SKIP_INSTALL_RPATH=ON
}
build() {
	ninja -C build -j"$JOBS"
}
check() {
	LD_LIBRARY_PATH="$PWD/build" ctest --test-dir build --output-on-failure
}
install() {
	DESTDIR=/work/dest ninja -C build install
}
