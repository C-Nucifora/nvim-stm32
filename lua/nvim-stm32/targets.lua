--- nvim-stm32: what a part number tells you about the chip.
---
--- Everything here is a table lookup on ST's part-number scheme:
---
---     STM32 F4 29 Z I T x
---           |  |  | | | temperature range
---           |  |  | | package
---           |  |  | flash size
---           |  |  pin count
---           |  device
---           series
---
--- Supporting another family is a new entry in M.families. It must never become
--- a branch in code.
local M = {}

---@class Stm32FamilyInfo
---@field family string
---@field core string
---@field fpu string|nil
---@field openocd_cfg string

--- Series code to family facts.
---@type table<string, Stm32FamilyInfo>
M.families = {
  C0 = {
    family = "STM32C0",
    core = "cortex-m0plus",
    fpu = nil,
    openocd_cfg = "target/stm32c0x.cfg",
  },
  F0 = {
    family = "STM32F0",
    core = "cortex-m0",
    fpu = nil,
    openocd_cfg = "target/stm32f0x.cfg",
  },
  F1 = {
    family = "STM32F1",
    core = "cortex-m3",
    fpu = nil,
    openocd_cfg = "target/stm32f1x.cfg",
  },
  F2 = {
    family = "STM32F2",
    core = "cortex-m3",
    fpu = nil,
    openocd_cfg = "target/stm32f2x.cfg",
  },
  F3 = {
    family = "STM32F3",
    core = "cortex-m4",
    fpu = "fpv4-sp-d16",
    openocd_cfg = "target/stm32f3x.cfg",
  },
  F4 = {
    family = "STM32F4",
    core = "cortex-m4",
    fpu = "fpv4-sp-d16",
    openocd_cfg = "target/stm32f4x.cfg",
  },
  F7 = {
    family = "STM32F7",
    core = "cortex-m7",
    fpu = "fpv5-d16",
    openocd_cfg = "target/stm32f7x.cfg",
  },
  G0 = {
    family = "STM32G0",
    core = "cortex-m0plus",
    fpu = nil,
    openocd_cfg = "target/stm32g0x.cfg",
  },
  G4 = {
    family = "STM32G4",
    core = "cortex-m4",
    fpu = "fpv4-sp-d16",
    openocd_cfg = "target/stm32g4x.cfg",
  },
  H5 = {
    family = "STM32H5",
    core = "cortex-m33",
    fpu = "fpv5-sp-d16",
    openocd_cfg = "target/stm32h5x.cfg",
  },
  H7 = {
    family = "STM32H7",
    core = "cortex-m7",
    fpu = "fpv5-d16",
    openocd_cfg = "target/stm32h7x.cfg",
    cores = {
      ["cortex-m4"] = { core = "cortex-m4", fpu = "fpv4-sp-d16" },
    },
  },
  L0 = {
    family = "STM32L0",
    core = "cortex-m0plus",
    fpu = nil,
    openocd_cfg = "target/stm32l0.cfg",
  },
  L1 = {
    family = "STM32L1",
    core = "cortex-m3",
    fpu = nil,
    openocd_cfg = "target/stm32l1.cfg",
  },
  L4 = {
    family = "STM32L4",
    core = "cortex-m4",
    fpu = "fpv4-sp-d16",
    openocd_cfg = "target/stm32l4x.cfg",
  },
  L5 = {
    family = "STM32L5",
    core = "cortex-m33",
    fpu = "fpv5-sp-d16",
    openocd_cfg = "target/stm32l5x.cfg",
  },
  U5 = {
    family = "STM32U5",
    core = "cortex-m33",
    fpu = "fpv5-sp-d16",
    openocd_cfg = "target/stm32u5x.cfg",
  },
  WB = {
    family = "STM32WB",
    core = "cortex-m4",
    fpu = "fpv4-sp-d16",
    openocd_cfg = "target/stm32wbx.cfg",
  },
  WL = {
    family = "STM32WL",
    core = "cortex-m4",
    fpu = nil,
    openocd_cfg = "target/stm32wlx.cfg",
  },
}

--- Flash-size code to size in KiB.
---@type table<string, integer>
M.flash_sizes = {
  ["3"] = 8,
  ["4"] = 16,
  ["6"] = 32,
  ["8"] = 64,
  B = 128,
  Z = 192,
  C = 256,
  D = 384,
  E = 512,
  F = 768,
  G = 1024,
  H = 1536,
  I = 2048,
  J = 4096,
}

--- SRAM in KiB by device code. The part number does not encode RAM.
---@type table<string, integer>
M.ram_kb = {
  STM32F429 = 256,
}

--- Device facts that a backend can observe during an explicit connection.
--- Debug IDs are not unique part numbers. 0x419 identifies the shared
--- STM32F42x/F43x debug block, so consumers compare it with this accepted list
--- instead of treating it as an exact chip name.
---@type table<string, table>
M.observed_devices = {
  STM32F401 = {
    device = "STM32F401",
    -- RM0368: xB/C and xD/E have distinct DBGMCU device IDs.
    debug_ids_by_flash = {
      B = { 0x423 },
      C = { 0x423 },
      D = { 0x433 },
      E = { 0x433 },
    },
    debug_idcode_address = 0xE0042000,
  },
  STM32F429 = {
    device = "STM32F429",
    debug_ids = { 0x419 },
    debug_idcode_address = 0xE0042000,
  },
}

--- Coarse erase boundaries shared by single-bank and dual-bank modes.
--- Bank two and DB1M can subdivide the 128 KiB blocks, never join them.
M.flash_erase = {
  STM32F429 = {
    origin = 0x08000000,
    sectors = {
      { size = 16 * 1024, count = 4 },
      { size = 64 * 1024, count = 1 },
      { size = 128 * 1024, count = 15 },
    },
  },
}

---@class Stm32Parts
---@field mcu string
---@field series string
---@field device string
---@field pins string|nil
---@field flash string|nil
---@field package string|nil
---@field temp string|nil

--- Split a part number into its coded fields.
---@param mcu string|nil
---@return Stm32Parts|nil
function M.parse(mcu)
  if type(mcu) ~= "string" then
    return nil
  end
  local rest = mcu:upper():match("^STM32([%u%d]+)$")
  if not rest or #rest < 4 then
    return nil
  end
  local series = rest:sub(1, 2)
  if not M.families[series] then
    return nil
  end

  local function code(i)
    local c = rest:sub(i, i)
    if c == "" or c == "X" then
      return nil
    end
    return c
  end

  return {
    mcu = mcu:upper(),
    series = series,
    device = "STM32" .. rest:sub(1, 4),
    pins = code(5),
    flash = code(6),
    package = code(7),
    temp = code(8),
  }
end

--- Resolve family and memory facts from a part number.
---@param mcu string|nil
---@param core? string
---@return table|nil
function M.resolve(mcu, core)
  local parts = M.parse(mcu)
  if not parts then
    return nil
  end
  local family = M.families[parts.series]
  local architecture = family.cores and family.cores[core] or family
  local observed = M.observed_devices[parts.device] or {}
  local debug_ids = observed.debug_ids
  if observed.debug_ids_by_flash then
    debug_ids = observed.debug_ids_by_flash[parts.flash]
  end
  local flash_erase = M.flash_erase[parts.device]
  return {
    device = parts.device,
    family = family.family,
    core = architecture.core,
    fpu = architecture.fpu,
    openocd_cfg = family.openocd_cfg,
    flash_kb = parts.flash and M.flash_sizes[parts.flash] or nil,
    ram_kb = M.ram_kb[parts.device],
    debug_ids = debug_ids and vim.deepcopy(debug_ids) or nil,
    debug_idcode_address = observed.debug_idcode_address,
    flash_erase = flash_erase and vim.deepcopy(flash_erase) or nil,
  }
end

--- Return the device name used by ST tools.
---@param mcu string|nil
---@return string|nil
function M.device_name(mcu)
  local parts = M.parse(mcu)
  if not parts then
    return nil
  end
  if parts.pins and parts.flash then
    return parts.device .. parts.pins .. parts.flash
  end
  return parts.device
end

return M
