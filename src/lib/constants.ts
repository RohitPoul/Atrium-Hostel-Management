// Centralized application constants, routes, React Query keys, and status styles.
// Update values here rather than duplicating magic strings across pages/components.

export const ATTENDANCE_SETTINGS_ID = "00000000-0000-0000-0000-000000000000";

export const APP_TIMEZONE = "Asia/Kolkata";

export const TOAST_DURATION_MS = 3000;

export const DEFAULT_ATTENDANCE_SETTINGS = {
  start_time: "09:00",
  end_time: "17:00",
  is_active: false,
  auto_mark_absent: false,
  time_interval: 30,
} as const;

export const ROUTES = {
  login: "/",
  dashboard: "/dashboard",
  buildings: "/buildings",
  addBuilding: "/buildings/add",
  editBuilding: (buildingId: string) => `/buildings/edit/${buildingId}`,
  blocks: (buildingId: string) => `/buildings/${buildingId}/blocks`,
  floors: (buildingId: string, blockId: string) =>
    `/buildings/${buildingId}/blocks/${blockId}/floors`,
  rooms: (buildingId: string, blockId: string, floorId: string) =>
    `/buildings/${buildingId}/blocks/${blockId}/floors/${floorId}/rooms`,
  roomDetails: (
    buildingId: string,
    blockId: string,
    floorId: string,
    roomId: string
  ) =>
    `/buildings/${buildingId}/blocks/${blockId}/floors/${floorId}/rooms/${roomId}`,
  addStudent: (
    buildingId: string,
    blockId: string,
    floorId: string,
    roomId: string
  ) =>
    `/buildings/${buildingId}/blocks/${blockId}/floors/${floorId}/rooms/${roomId}/add-student`,
  editStudent: (
    buildingId: string,
    blockId: string,
    floorId: string,
    roomId: string,
    studentId: string
  ) =>
    `/buildings/${buildingId}/blocks/${blockId}/floors/${floorId}/rooms/${roomId}/edit-student/${studentId}`,
  attendance: "/attendance",
  attendanceSettings: "/attendance/settings",
  calendar: "/calendar",
  tracking: "/tracking",
  analytics: "/analytics",
  studentExchange: "/student-exchange",
  profile: "/profile",
} as const;

export const QUERY_KEYS = {
  attendanceSettings: ["attendance-settings", ATTENDANCE_SETTINGS_ID] as const,
  dashboardOverview: (date: string) => ["dashboard-overview", date] as const,
  recognitionHealth: ["recognition-health"] as const,
  buildings: ["buildings"] as const,
  building: (id?: string) => ["building", id] as const,
  blocks: (buildingId?: string) => ["blocks", buildingId] as const,
  block: (id?: string) => ["block", id] as const,
  floors: (blockId?: string) => ["floors", blockId] as const,
  rooms: (blockId?: string, floorId?: string) =>
    ["rooms", blockId, floorId] as const,
  room: (roomId?: string) => ["room", roomId] as const,
  students: (roomId?: string) => ["students", roomId] as const,
} as const;

export const ATTENDANCE_STATUS_LABELS = {
  P: "Present",
  A: "Absent",
  L: "Leave",
  H: "Holiday",
} as const;

export const ATTENDANCE_STATUS_COLORS = {
  P: "bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 border border-emerald-500/25",
  A: "bg-rose-500/15 text-rose-700 dark:text-rose-300 border border-rose-500/25",
  L: "bg-amber-500/15 text-amber-700 dark:text-amber-300 border border-amber-500/25",
  H: "bg-sky-500/15 text-sky-700 dark:text-sky-300 border border-sky-500/25",
  "-": "bg-muted text-muted-foreground border border-border",
} as const;
