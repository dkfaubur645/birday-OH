// The Import and Export section of Settings: export and import a Birday backup, import the events of contacts
// (asked first in a sheet, as the original's first-launch sheet), and the auto export switch.
import type { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Space, Type } from '../../theme/Theme';
import { PrimaryButton, SecondaryButton } from '../../kit/Kit';
import { EventFormat } from '../../common/EventFormat';
import { backupMessage, BackupResult, exportBackup, importBackup } from '../../common/Backup';
import { importFromContacts } from '../../common/Contacts';
import { ImportOutcome } from '../../common/Exchange';
import { SwitchDef } from './SettingsDefs';
import { SettingsSwitchRow, SettingsTextRow } from './SettingsParts';

const TAG = 'BackupRows';

@ComponentV2
export struct BackupRows {
  @Param @Require autoExport: SwitchDef;
  @Event onAutoExport: (isOn: boolean) => void = (isOn: boolean) => {
  };
  @Local contactsShown: boolean = false;
  private busy: boolean = false;

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async runBackup(exporting: boolean): Promise<void> {
    const ctx = this.getUIContext().getHostContext();
    if (this.busy || ctx === undefined) {
      return;
    }
    this.busy = true;
    try {
      const result: BackupResult = exporting ? await exportBackup(ctx as common.Context) :
        await importBackup(ctx as common.Context);
      const name = backupMessage(result, exporting);
      if (name !== '') {
        this.toast(EventFormat.str(name));
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'backup failed: %{public}s', JSON.stringify(e));
      this.toast(EventFormat.str(exporting ? 'birday_export_failure' : 'birday_import_failure'));
    }
    this.busy = false;
  }

  private async importContacts(): Promise<void> {
    this.contactsShown = false;
    const outcome: ImportOutcome = await importFromContacts();
    if (outcome.result === BackupResult.CANCELLED) {
      return;
    }
    if (outcome.result === BackupResult.NOTHING) {
      this.toast(EventFormat.str('import_nothing_found'));
    } else if (outcome.result === BackupResult.DONE) {
      this.toast(EventFormat.str('import_success'));
    } else {
      this.toast(EventFormat.str('import_failed'));
    }
  }

  @Builder
  contactsSheet() {
    Column({ space: Space.m }) {
      Text($r('app.string.import_contacts_title'))
        .fontSize(Type.title)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textPrimary)
        .textAlign(TextAlign.Center)
        .width('100%')
      Text($r('app.string.import_contacts_bottom_sheet_description'))
        .fontSize(Type.body)
        .fontColor(AppColors.textSecondary)
        .textAlign(TextAlign.Center)
        .width('100%')
      Row({ space: Space.m }) {
        SecondaryButton({
          label: $r('app.string.no_thanks'),
          eid: 'contacts_no',
          onTap: () => {
            this.contactsShown = false;
          }
        })
          .layoutWeight(1)
        PrimaryButton({
          label: $r('app.string.yes_import'),
          eid: 'contacts_import',
          onTap: () => {
            this.importContacts();
          }
        })
          .layoutWeight(1)
      }
      .width('100%')
    }
    .id('contacts_sheet')
    .width('100%')
    .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.xl })
  }

  build() {
    Column() {
      SettingsTextRow({
        title: $r('app.string.birday_export_title'),
        description: $r('app.string.birday_export_description'),
        eid: 'set_export',
        onTap: () => {
          this.runBackup(true);
        }
      })
      SettingsTextRow({
        title: $r('app.string.birday_import_title'),
        description: $r('app.string.birday_import_description'),
        eid: 'set_import',
        onTap: () => {
          this.runBackup(false);
        }
      })
      SettingsTextRow({
        title: $r('app.string.import_contacts_title'),
        description: $r('app.string.import_contacts_description'),
        eid: 'set_import_contacts',
        onTap: () => {
          this.contactsShown = true;
        }
      })
      SettingsSwitchRow({
        def: this.autoExport,
        onToggle: (isOn: boolean) => {
          this.onAutoExport(isOn);
        }
      })
    }
    .width('100%')
    .bindSheet(this.contactsShown, this.contactsSheet(), {
      height: SheetSize.FIT_CONTENT,
      preferType: SheetType.BOTTOM,
      dragBar: true,
      showClose: false,
      onDisappear: () => {
        this.contactsShown = false;
      }
    })
  }
}
