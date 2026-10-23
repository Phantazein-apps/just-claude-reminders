export interface Reminder {
    id: string;
    name: string;
    body: string | null;
    completed: boolean;
    completionDate: string | null;
    dueDate: string | null;
    remindMeDate: string | null;
    priority: number;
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
