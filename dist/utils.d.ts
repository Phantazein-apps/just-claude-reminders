/**
 * Run a command in the EventKit helper. EventKit sees every list, including
 * shared lists and lists inside groups, which the Reminders scripting
 * dictionary (JXA/AppleScript) silently omits.
 */
export declare function runHelper<T>(command: string, args?: Record<string, unknown>): Promise<T>;
/**
 * EventKit has no public "flagged" property, so flags are set through the
 * scripting dictionary. Returns false when the reminder lives in a list the
 * scripting dictionary cannot see.
 */
export declare function setFlagged(id: string, flagged: boolean): Promise<boolean>;
