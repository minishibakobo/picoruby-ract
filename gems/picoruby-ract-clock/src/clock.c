/* The clock of picoruby-ractor, which every board that it runs on has, for Ruby. */
#include <mruby.h>
#include <mruby/presym.h>
#include "ractor_hal.h"

/* RactClock.now: seconds, as a Float */
static mrb_value
clock_now(mrb_state *mrb, mrb_value self)
{
  (void)self;
  return mrb_float_value(mrb, (mrb_float)ractor_now_us() / 1000000);
}

void
mrb_picoruby_ract_clock_gem_init(mrb_state *mrb)
{
  struct RClass *clock = mrb_define_module_id(mrb, MRB_SYM(RactClock));
  mrb_define_module_function_id(mrb, clock, MRB_SYM(now), clock_now, MRB_ARGS_NONE());
}

void
mrb_picoruby_ract_clock_gem_final(mrb_state *mrb)
{
  (void)mrb;
}
