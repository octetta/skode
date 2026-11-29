//// Automation lane definitions, trajectories, and DSL serialization.
////
//// Mirrors SK3 4.0.0+ Universal Automation Lanes (`auto!`, `aa`, `as`, `ap`, `ad`).

import gleam/int
import gleam/list
import gleam/string
import skode/param

pub type SynthOp {
  Pitch
  Amp
  FilterFreq
  FilterRes
  Pan
  Pwm
  CzDistortion
  PitchBend
  AmpBend
  DelaySend
  NoiseMix
}

pub fn synth_op_to_string(op: SynthOp) -> String {
  case op {
    Pitch -> "pitch"
    Amp -> "amp"
    FilterFreq -> "filter"
    FilterRes -> "res"
    Pan -> "pan"
    Pwm -> "pwm"
    CzDistortion -> "cz"
    PitchBend -> "bend"
    AmpBend -> "amp_bend"
    DelaySend -> "delay_send"
    NoiseMix -> "noise"
  }
}

pub type Curve {
  Linear
  Quadratic
  Exponential
}

pub fn curve_to_string(curve: Curve) -> String {
  case curve {
    Linear -> "linear"
    Quadratic -> "quad"
    Exponential -> "exp"
  }
}

pub type Operand {
  Const(Float)
  Param(Int)
}

pub fn operand_to_string(op: Operand) -> String {
  case op {
    Const(v) -> param.format_float(v)
    Param(idx) -> "param" <> int.to_string(idx)
  }
}

pub type Instruction {
  Set(dest: SynthOp, val: Operand)
  Ramp(dest: SynthOp, val: Operand, duration: Float, curve: Curve)
  Wait(duration: Float)
  Sustain
  Loop(target_step: Int, count: Int)
  End
}

pub fn instruction_to_string(instr: Instruction) -> String {
  case instr {
    Set(dest, val) ->
      "set " <> synth_op_to_string(dest) <> " " <> operand_to_string(val)
    Ramp(dest, val, dur, curve) ->
      "ramp "
      <> synth_op_to_string(dest)
      <> " "
      <> operand_to_string(val)
      <> " in "
      <> param.format_float(dur)
      <> " "
      <> curve_to_string(curve)
    Wait(dur) -> "wait " <> param.format_float(dur)
    Sustain -> "sustain"
    Loop(target, count) ->
      "loop " <> int.to_string(target) <> " " <> int.to_string(count)
    End -> "end"
  }
}

pub type AutoDef {
  AutoDef(id: Int, name: String, instructions: List(Instruction))
}

pub fn default(id: Int) -> AutoDef {
  AutoDef(id: id, name: "auto_" <> int.to_string(id), instructions: [])
}

/// Serialize automation definition into SK3 canonical `[ ... ] <id> auto!` script.
pub fn to_skode(def: AutoDef) -> String {
  let body =
    list.map(def.instructions, instruction_to_string)
    |> string.join(", ")
  "[ " <> body <> " ] " <> int.to_string(def.id) <> " auto!"
}

/// Convenience builder: single linear ramp trajectory from start to target.
pub fn linear_ramp(
  id: Int,
  dest: SynthOp,
  start_val: Float,
  target_val: Float,
  duration: Float,
) -> AutoDef {
  AutoDef(id: id, name: "ramp_" <> int.to_string(id), instructions: [
    Set(dest, Const(start_val)),
    Ramp(dest, Const(target_val), duration, Linear),
    End,
  ])
}

/// Realtime step opcode: start automation lane execution (`as <lane>`).
pub fn auto_start(lane: Int) -> String {
  "as " <> int.to_string(lane)
}

/// Realtime step opcode: stop automation lane execution (`ap <lane>`).
pub fn auto_stop(lane: Int) -> String {
  "ap " <> int.to_string(lane)
}

/// Realtime step opcode: attach definition to lane (`aa <lane> <def_id>`).
pub fn auto_attach(lane: Int, def_id: Int) -> String {
  "aa " <> int.to_string(lane) <> " " <> int.to_string(def_id)
}

/// Realtime step opcode: detach lane (`ad <lane>`).
pub fn auto_detach(lane: Int) -> String {
  "ad " <> int.to_string(lane)
}
