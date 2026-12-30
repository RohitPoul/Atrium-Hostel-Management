import { Toaster } from "@/components/ui/toaster";
import { Toaster as Sonner } from "@/components/ui/sonner";
import { TooltipProvider } from "@/components/ui/tooltip";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { BrowserRouter, Routes, Route } from "react-router-dom";
import { useState } from "react";
import { AuthProvider } from "@/contexts/AuthContext";
import { ThemeProvider } from "@/contexts/ThemeProvider";
import { ErrorBoundary } from "@/components/shared/ErrorBoundary";
import { ProtectedRoute } from "@/components/auth/ProtectedRoute";
import AttendanceScheduler from "@/components/attendance/AttendanceScheduler";

// Pages
import Index from "./pages/Index";
import Dashboard from "./pages/Dashboard";
import BuildingsPage from "./pages/BuildingsPage";
import BuildingFormPage from "./pages/BuildingFormPage";
import BlocksPage from "./pages/BlocksPage";
import FloorsPage from "./pages/FloorsPage";
import RoomsPage from "./pages/RoomsPage";
import RoomDetailsPage from "./pages/RoomDetailsPage";
import StudentFormPage from "./pages/StudentFormPage";
import AttendancePage from "./pages/AttendancePage";
import AttendanceSettingsPage from "./pages/AttendanceSettingsPage";
import CalendarPage from "./pages/CalendarPage";
import ProfilePage from "./pages/ProfilePage";
import TrackingReportPage from "./pages/TrackingReportPage";
import AnalyticsPage from "./pages/AnalyticsPage";
import NotFound from "./pages/NotFound";
import StudentExchangePage from "./pages/StudentExchangePage";

const App = () => {
  // Create a new QueryClient instance inside the component
  const [queryClient] = useState(() => new QueryClient());

  return (
    <ErrorBoundary>
      <ThemeProvider>
        <QueryClientProvider client={queryClient}>
          <TooltipProvider>
            <Toaster />
            <Sonner />
            <BrowserRouter>
              <AuthProvider>
                <AttendanceScheduler />
                <Routes>
              <Route path="/" element={<Index />} />

              {/* Protected Routes */}
              <Route
                path="/dashboard"
                element={
                  <ProtectedRoute>
                    <Dashboard />
                  </ProtectedRoute>
                }
              />

              {/* Building Routes */}
              <Route
                path="/buildings"
                element={
                  <ProtectedRoute>
                    <BuildingsPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/buildings/add"
                element={
                  <ProtectedRoute>
                    <BuildingFormPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/buildings/edit/:buildingId"
                element={
                  <ProtectedRoute>
                    <BuildingFormPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/buildings/:buildingId/blocks"
                element={
                  <ProtectedRoute>
                    <BlocksPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/buildings/:buildingId/blocks/:blockId/floors"
                element={
                  <ProtectedRoute>
                    <FloorsPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/buildings/:buildingId/blocks/:blockId/floors/:floorId/rooms"
                element={
                  <ProtectedRoute>
                    <RoomsPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/buildings/:buildingId/blocks/:blockId/floors/:floorId/rooms/:roomId"
                element={
                  <ProtectedRoute>
                    <RoomDetailsPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/buildings/:buildingId/blocks/:blockId/floors/:floorId/rooms/:roomId/edit"
                element={
                  <ProtectedRoute>
                    <RoomsPage />
                  </ProtectedRoute>
                }
              />

              {/* Student Routes */}
              <Route
                path="/buildings/:buildingId/blocks/:blockId/floors/:floorId/rooms/:roomId/add-student"
                element={
                  <ProtectedRoute>
                    <StudentFormPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/buildings/:buildingId/blocks/:blockId/floors/:floorId/rooms/:roomId/edit-student/:studentId"
                element={
                  <ProtectedRoute>
                    <StudentFormPage />
                  </ProtectedRoute>
                }
              />

              {/* Attendance Routes */}
              <Route
                path="/attendance"
                element={
                  <ProtectedRoute>
                    <AttendancePage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/attendance/settings"
                element={
                  <ProtectedRoute>
                    <AttendanceSettingsPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/calendar"
                element={
                  <ProtectedRoute>
                    <CalendarPage />
                  </ProtectedRoute>
                }
              />

              {/* Attendance Report Routes */}
              <Route
                path="/tracking"
                element={
                  <ProtectedRoute>
                    <TrackingReportPage />
                  </ProtectedRoute>
                }
              />
              {/* Backward compatibility routes */}
              <Route
                path="/absences"
                element={
                  <ProtectedRoute>
                    <TrackingReportPage />
                  </ProtectedRoute>
                }
              />
              <Route
                path="/absence-report"
                element={
                  <ProtectedRoute>
                    <TrackingReportPage />
                  </ProtectedRoute>
                }
              />

              {/* Analytics Route */}
              <Route
                path="/analytics"
                element={
                  <ProtectedRoute>
                    <AnalyticsPage />
                  </ProtectedRoute>
                }
              />

              {/* Student Exchange System */}
              <Route
                path="/student-exchange"
                element={
                  <ProtectedRoute>
                    <StudentExchangePage />
                  </ProtectedRoute>
                }
              />

              {/* Profile Route */}
              <Route
                path="/profile"
                element={
                  <ProtectedRoute>
                    <ProfilePage />
                  </ProtectedRoute>
                }
              />

              {/* 404 Route */}
              <Route path="*" element={<NotFound />} />
                </Routes>
              </AuthProvider>
            </BrowserRouter>
          </TooltipProvider>
        </QueryClientProvider>
      </ThemeProvider>
    </ErrorBoundary>
  );
};

export default App;
