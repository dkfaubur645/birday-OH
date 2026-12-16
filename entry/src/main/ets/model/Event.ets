// Entity "Event" from the AppSpec (persistence: preferences). Generated shape; the data work item may extend it,
// keeping EventData, toJSON and fromJSON in step with the fields.

/** Event as plain data: what goes to storage and comes back from it. */
export interface EventData {
  id: number;
  type: string;
  name: string;
  surname: string;
  favorite: boolean;
  yearMatter: boolean;
  originalDate: string;
  notes: string;
}

@ObservedV2
export class Event {
  @Trace id: number = 0;
  @Trace type: string = 'BIRTHDAY';
  @Trace name: string = '';
  @Trace surname: string = '';
  @Trace favorite: boolean = false;
  @Trace yearMatter: boolean = true;
  @Trace originalDate: string = '';
  @Trace notes: string = '';

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): EventData {
    return {
      id: this.id,
      type: this.type,
      name: this.name,
      surname: this.surname,
      favorite: this.favorite,
      yearMatter: this.yearMatter,
      originalDate: this.originalDate,
      notes: this.notes,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as EventData[]).map((d: EventData) => Event.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: EventData): Event {
    const item = new Event();
    if (d.id !== undefined) {
      item.id = d.id;
    }
    if (d.type !== undefined) {
      item.type = d.type;
    }
    if (d.name !== undefined) {
      item.name = d.name;
    }
    if (d.surname !== undefined) {
      item.surname = d.surname;
    }
    if (d.favorite !== undefined) {
      item.favorite = d.favorite;
    }
    if (d.yearMatter !== undefined) {
      item.yearMatter = d.yearMatter;
    }
    if (d.originalDate !== undefined) {
      item.originalDate = d.originalDate;
    }
    if (d.notes !== undefined) {
      item.notes = d.notes;
    }
    return item;
  }
}
