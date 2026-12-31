#include <mruby.h>
#include <mruby/irep.h>
#include <mruby/opcode.h>
#include <mruby/proc.h>
#include <mruby/presym.h>

/* The bytes that the operands of an instruction take: alone, and after OP_EXT1, OP_EXT2 and OP_EXT3, which widen the
 * first operand, the second, and both. */
static const uint8_t operands[][4] = {
#define Z   { 0, 0, 0, 0 }
#define B   { 1, 2, 1, 2 }
#define BB  { 2, 3, 3, 4 }
#define BBB { 3, 4, 4, 5 }
#define BS  { 3, 4, 3, 4 }
#define BSS { 5, 6, 5, 6 }
#define S   { 2, 2, 2, 2 }
#define W   { 3, 3, 3, 3 }
#define OPCODE(name, kind) kind,
#include <mruby/ops.h>
#undef OPCODE
#undef Z
#undef B
#undef BB
#undef BBB
#undef BS
#undef BSS
#undef S
#undef W
};

static mrb_bool
uses_self(const mrb_irep *irep)
{
  const mrb_code *pc = irep->iseq, *end = pc + irep->ilen;
  while (pc < end) {
    int wide = 0;
    uint8_t op = *pc++;
    if (op == OP_EXT1 || op == OP_EXT2 || op == OP_EXT3) {
      wide = op == OP_EXT1 ? 1 : op == OP_EXT2 ? 2 : 3;
      op = *pc++;
    }
    switch (op) {
    case OP_LOADSELF: case OP_RETSELF: case OP_SSEND: case OP_SSEND0: case OP_SSENDB:
    case OP_GETIV: case OP_SETIV: case OP_SUPER:
      return TRUE;
    default:
      pc += operands[op][wide];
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
 *   proc.uses_self? -> true or false
 *
 * Whether the block reads self, one of its instance variables, or calls a method on it, itself or in a block inside.
 *
 *   proc { 1 + 2 }.uses_self?          # => false
 *   proc { [1].map { @a } }.uses_self? # => true
 *
 * A `def` or a `class` in the block that uses its own self counts too. false for a Proc that is written in C.
 */
static mrb_value
proc_uses_self_p(mrb_state *mrb, mrb_value self)
{
  const struct RProc *p = mrb_proc_ptr(self);
  return mrb_bool_value(!MRB_PROC_CFUNC_P(p) && uses_self(p->body.irep));
}

void
mrb_picoruby_proc_self_gem_init(mrb_state *mrb)
{
  mrb_define_method_id(mrb, mrb->proc_class, MRB_SYM_Q(uses_self), proc_uses_self_p, MRB_ARGS_NONE());
}

void
mrb_picoruby_proc_self_gem_final(mrb_state *mrb)
{
}
