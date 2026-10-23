export interface Reminder {
  id: string;
  name: string;
  body: string | null;
  completed: boolean;
  completionDate: string | null;
  dueDate: string | null; // "YYYY-MM-DD" for all-day, ISO 8601 otherwise
  remindMeDate: string | null;
  priority: number; // 0 = none, 1 = high, 5 = medium, 9 = low
  list: string | null;
  listId: string | null;
}

export interface ReminderList {
  id: string;
  name: string;
  color: string | null;
  account: string;
  writable: boolean;
}
