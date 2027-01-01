#include <mruby.h>
#include <mruby/irep.h>
#include <mruby/opcode.h>
#include <mruby/proc.h>
#include <mruby/presym.h>

/* The instruction after the one at pc. How many bytes the operands take, also after OP_EXT1, OP_EXT2 and OP_EXT3, which
 * widen them, is what the FETCH_ macros of mruby/opcode.h say. */
static const mrb_code*
next_instruction(const mrb_code *pc)
{
  uint32_t a = 0;
  uint16_t b = 0, c = 0;
  uint8_t op = *pc++;
  switch (op) {
  case OP_EXT1:
    switch (*pc++) {
#define OPCODE(name, kind) case OP_ ## name: FETCH_ ## kind ## _1(); break;
#include <mruby/ops.h>
#undef OPCODE
    }
    break;
  case OP_EXT2:
    switch (*pc++) {
#define OPCODE(name, kind) case OP_ ## name: FETCH_ ## kind ## _2(); break;
#include <mruby/ops.h>
#undef OPCODE
    }
    break;
  case OP_EXT3:
    switch (*pc++) {
#define OPCODE(name, kind) case OP_ ## name: FETCH_ ## kind ## _3(); break;
#include <mruby/ops.h>
#undef OPCODE
    }
    break;
  default:
    switch (op) {
#define OPCODE(name, kind) case OP_ ## name: FETCH_ ## kind(); break;
#include <mruby/ops.h>
#undef OPCODE
    }
  }
  (void)a; (void)b; (void)c;
  return pc;
}

static mrb_bool
uses_self(const mrb_irep *irep)
{
  const mrb_code *end = irep->iseq + irep->ilen;
  for (const mrb_code *pc = irep->iseq; pc < end; pc = next_instruction(pc)) {
    switch (*pc == OP_EXT1 || *pc == OP_EXT2 || *pc == OP_EXT3 ? pc[1] : *pc) {
    case OP_LOADSELF: case OP_RETSELF: case OP_SSEND: case OP_SSEND0: case OP_SSENDB:
    case OP_GETIV: case OP_SETIV: case OP_SUPER:
      return TRUE;
    }
  }
  /* The blocks in it have the same self. A `def` or a `class` in it has another, but is counted as well */
  for (int i = 0; i < irep->rlen; i++) {
    if (uses_self(irep->reps[i])) return TRUE;
  }
  return FALSE;
}

/*
 * call-seq:
 *   ProcSelf.used_by?(proc) -> true or false
 *
 * Whether the block reads self, one of its instance variables, or calls a method on it, itself or in a block inside.
 *
 *   ProcSelf.used_by?(proc { 1 + 2 })          # => false
 *   ProcSelf.used_by?(proc { [1].map { @a } }) # => true
 *
 * A `def` or a `class` in the block that uses its own self counts too. false for a Proc that is written in C.
 */
static mrb_value
used_by_p(mrb_state *mrb, mrb_value self)
{
  mrb_value block = mrb_get_arg1(mrb);
  (void)self;
  mrb_check_type(mrb, block, MRB_TT_PROC);
  const struct RProc *p = mrb_proc_ptr(block);
  return mrb_bool_value(!MRB_PROC_CFUNC_P(p) && uses_self(p->body.irep));
}

void
mrb_picoruby_proc_self_gem_init(mrb_state *mrb)
{
  struct RClass *proc_self = mrb_define_module_id(mrb, MRB_SYM(ProcSelf));
  mrb_define_class_method_id(mrb, proc_self, MRB_SYM_Q(used_by), used_by_p, MRB_ARGS_REQ(1));
}

void
mrb_picoruby_proc_self_gem_final(mrb_state *mrb)
{
}
