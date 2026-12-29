// Debug output for local builds. The template includes it only when LOCAL is defined.
// dump(x, y) prints the names and values of variables to standard error (cpp-dump).
#pragma once
#include <cpp-dump.hpp>
#define dump(...) cpp_dump(__VA_ARGS__)
namespace cp = cpp_dump;
CPP_DUMP_SET_OPTION_GLOBAL(max_line_width, 80);
CPP_DUMP_SET_OPTION_GLOBAL(log_label_func, cp::log_label::filename());
CPP_DUMP_SET_OPTION_GLOBAL(enable_asterisk, true);
// Print types that have val(), such as ACL's modint
CPP_DUMP_DEFINE_EXPORT_OBJECT_GENERIC(val());
