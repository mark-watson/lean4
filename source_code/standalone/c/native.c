#include <lean/lean.h>
#include <unistd.h>

/* FNV-1a, 64-bit. The string is borrowed (@&), so no lean_dec_ref. */
uint64_t ts_fnv1a(b_lean_obj_arg s) {
  const unsigned char *p = (const unsigned char *)lean_string_cstr(s);
  size_t n = lean_string_size(s) - 1;  /* size counts the NUL */
  uint64_t h = 14695981039346656037ULL;
  for (size_t i = 0; i < n; i++) {
    h ^= p[i];
    h *= 1099511628211ULL;
  }
  return h;
}

/* An IO action: takes the world token, returns an IO result. */
lean_obj_res ts_hostname(lean_obj_arg world) {
  char buf[256];
  if (gethostname(buf, sizeof buf) != 0) {
    return lean_io_result_mk_error(
      lean_mk_io_user_error(lean_mk_string("gethostname failed")));
  }
  buf[sizeof buf - 1] = '\0';
  return lean_io_result_mk_ok(lean_mk_string(buf));
}
