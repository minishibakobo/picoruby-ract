/* Ract asks Process for two things: the number of the process, to see that it was forked, and a clock. */
#include <mruby.h>
#include <mruby/presym.h>
#include <mruby/variable.h>

#include "ractor_hal.h" /* the clock of picoruby-ractor, for every board that it runs on */

enum { MONOTONIC = 1 };

/* Nothing forks on a board. */
static mrb_value
process_pid(mrb_state *mrb, mrb_value self)
{
  (void)self;
  return mrb_int_value(mrb, 1);
}

/* Process.clock_gettime(Process::CLOCK_MONOTONIC): seconds, as a Float */
static mrb_value
process_clock_gettime(mrb_state *mrb, mrb_value self)
{
  (void)self;
  mrb_int id;
  mrb_get_args(mrb, "i", &id);
  if (id != MONOTONIC) mrb_raise(mrb, E_ARGUMENT_ERROR, "only Process::CLOCK_MONOTONIC is here");
  return mrb_float_value(mrb, (mrb_float)ractor_now_us() / 1000000);
}

void
mrb_picoruby_ract_process_gem_init(mrb_state *mrb)
{
  struct RClass *process = mrb_define_module_id(mrb, MRB_SYM(Process));
  mrb_define_const_id(mrb, process, MRB_SYM(CLOCK_MONOTONIC), mrb_int_value(mrb, MONOTONIC));
  mrb_define_module_function_id(mrb, process, MRB_SYM(pid), process_pid, MRB_ARGS_NONE());
  mrb_define_module_function_id(mrb, process, MRB_SYM(clock_gettime), process_clock_gettime, MRB_ARGS_REQ(1));
}

void
mrb_picoruby_ract_process_gem_final(mrb_state *mrb)
{
  (void)mrb;
}
