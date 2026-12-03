// SPDX-FileCopyrightText: 2024 Carl Schwan <carlschwan@kde.org>
// SPDX-License-Identifier: LGPL-2.1-or-later
pragma ComponentBehavior: Bound;

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts

import org.kde.kitemmodels
import org.kde.kirigami as Kirigami
import org.kde.kirigami.actioncollection as AC
import org.kde.ki18n

Kirigami.ScrollablePage {
    id: root

    property alias model: actionModel

    /*!
     * Whether shortcuts without modifiers (single keys such as Space,
     * Backspace or plain letters) can be recorded. This matches the classic
     * KShortcutsDialog::LetterShortcutsAllowed behavior.
     *
     * Default is false: only key combinations with modifiers (plus special
     * keys like F1 or cursor keys, which always work) finish recording.
     *
     * Applications where single-key shortcuts are standard (e.g. image
     * viewers) can opt in, for example via the settings module's
     * initialProperties:
     * \qml
     * initialProperties: () => ({ allowModifierlessShortcuts: true })
     * \endqml
     */
    property bool allowModifierlessShortcuts: false

    title: _tr.i18nc("@title:window", "Shortcuts")

    actions: Kirigami.Action {
        displayComponent: Kirigami.SearchField {
            placeholderText: _tr.i18nc("@label:textbox", "Filter…")
            onTextChanged: searchFilterProxyModel.setFilterFixedString(text);
        }
    }

    KI18nContext {
        id: _tr
        translationDomain: "kirigami-app-components"
    }

    ListView {
        id: listView

        currentIndex: -1

        model: KSortFilterProxyModel {
            id: searchFilterProxyModel
            sourceModel: AC.ActionModel {
                id: actionModel
                // TODO: this should just fetch all actions of all collections
                collectionName: "org.kde.collection"
                shownActions: AC.ActionModel.ActiveActions
            }

            filterRole: AC.ActionModel.SearchTextRole
            filterCaseSensitivity: Qt.CaseInsensitive
        }

        section {
            property: "actionCollection"
            criteria: ViewSection.FullString
            delegate: Kirigami.ListSectionHeader {
                required property string section
                text: section
                width: ListView.view.width
            }
        }

        component ShortcutDelegate : QQC.ItemDelegate {
            id: shortcutDelegate

            required property int index
            required property var model

            width: ListView.view.width
            text: model.actionDescription.text.replace(/&([^&])/g, "$1").replace("&&", "&")

            Accessible.description: model.actionDescription.shortcut

            contentItem: RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Icon {
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: implicitWidth
                    source: shortcutDelegate.model.actionDescription.icon.name || shortcutDelegate.model.actionDescription.icon.source
                }

                QQC.Label {
                    text: shortcutDelegate.text
                    Layout.fillWidth: true
                    Accessible.ignored: true
                }

                QQC.Label {
                    id: shortcutLabel
                    text: shortcutDelegate.model.shortcut
                    Accessible.ignored: true
                }
                Kirigami.Separator {
                    visible: alternateShortcutLabel.text.length > 0 && shortcutLabel.text.length > 0
                    Layout.fillHeight: true
                }
                QQC.Label {
                    id: alternateShortcutLabel
                    visible: text.length > 0
                    text: shortcutDelegate.model.alternateShortcut
                    Accessible.ignored: true
                }
            }

            onClicked: {
                shortcutDialog.title = _tr.i18nc("@title:window", "Shortcut: %1",  shortcutDelegate.text);
                shortcutDialog.actionDescription = model.actionDescription;
                shortcutDialog.keySequence = model.shortcut;
                shortcutDialog.alternateKeySequence = model.alternateShortcut;
                shortcutDialog.sourceIndex = listView.model.mapToSource(listView.model.index(shortcutDelegate.index, 0));
                shortcutDialog.open()
            }
        }

        delegate: ShortcutDelegate { }

        QQC.Dialog {
            id: shortcutDialog

            width: Math.max(implicitWidth, Kirigami.Units.gridUnit * 20)
            property AC.ActionData actionDescription
            property alias keySequence: keySequenceItem.keySequence
            property alias alternateKeySequence: alternateKeySequenceItem.keySequence
            // Filtering can remove the delegate while its shortcut is being edited.
            property var sourceIndex
            modal: true

            parent: root.QQC.Overlay.overlay

            contentItem: ColumnLayout {
                spacing: 0
                KeySequenceItem {
                    id: keySequenceItem
                    Layout.fillWidth: true
                    modifierlessAllowed: root.allowModifierlessShortcuts
                    checkForConflictsAgainst: AC.KeySequenceHelper.GlobalShortcuts | AC.KeySequenceHelper.OwnShortcuts

                    defaultKeySequence: shortcutDialog.actionDescription?.defaultShortcut ?? ""

                    label: _tr.i18nc("@label", "Shortcut:")
                    onKeySequenceModified: {
                        actionModel.setData(shortcutDialog.sourceIndex, keySequence, AC.ActionModel.ShortcutRole);
                    }

                    onErrorOccurred: (title, message) => {
                        root.QQC.ApplicationWindow.showPassiveNotification(title + '\n' + message);
                    }

                    onShowStealShortcutDialog: (title, message, sequence) => {
                        stealShortcutDialog.title = title
                        stealShortcutDialog.message = message;
                        stealShortcutDialog.sequence = sequence;
                        stealShortcutDialog.parent = root.QQC.Overlay.overlay;
                        stealShortcutDialog.sequenceItem = this;
                        stealShortcutDialog.open();
                    }
                }

                KeySequenceItem {
                    id: alternateKeySequenceItem
                    Layout.fillWidth: true
                    modifierlessAllowed: root.allowModifierlessShortcuts
                    checkForConflictsAgainst: AC.KeySequenceHelper.GlobalShortcuts | AC.KeySequenceHelper.OwnShortcuts

                    defaultKeySequence: shortcutDialog.actionDescription?.defaultAlternateShortcut ?? ""

                    label: _tr.i18nc("@label", "Alternative:")

                    onKeySequenceModified: {
                        actionModel.setData(shortcutDialog.sourceIndex, keySequence, AC.ActionModel.AlternateShortcutRole);
                    }

                    onErrorOccurred: (title, message) => {
                        root.QQC.ApplicationWindow.showPassiveNotification(title + '\n' + message);
                    }

                    onShowStealShortcutDialog: (title, message, sequence) => {
                        stealShortcutDialog.title = title
                        stealShortcutDialog.message = message;
                        stealShortcutDialog.sequence = sequence;
                        stealShortcutDialog.parent = root.QQC.Overlay.overlay;
                        stealShortcutDialog.sequenceItem = this;
                        stealShortcutDialog.open();
                    }
                }

                QQC.Dialog {
                    id: stealShortcutDialog

                    property string message
                    property var sequence
                    property KeySequenceItem sequenceItem

                    modal: true

                    contentItem: QQC.Label {
                        text: stealShortcutDialog.message
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }

                    standardButtons: Kirigami.PromptDialog.Apply | Kirigami.PromptDialog.Cancel

                    onApplied: {
                        sequenceItem.stealStandardShortcut(sequence);
                        close();
                    }

                    onRejected: close()
                }
            }

            footer: RowLayout {
                QQC.DialogButtonBox {
                    Layout.fillWidth: true
                    standardButtons: QQC.DialogButtonBox.Close | QQC.DialogButtonBox.Reset
                    onRejected: shortcutDialog.close();
                    onReset: {
                        actionModel.reset(shortcutDialog.sourceIndex);
                        shortcutDialog.keySequence = actionModel.data(shortcutDialog.sourceIndex, AC.ActionModel.ShortcutRole);
                        shortcutDialog.alternateKeySequence = actionModel.data(shortcutDialog.sourceIndex, AC.ActionModel.AlternateShortcutRole);
                    }
                    leftPadding: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
                    topPadding: Kirigami.Units.smallSpacing
                    rightPadding: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
                    bottomPadding: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
                }
            }
        }

        Kirigami.PlaceholderMessage {
            width: parent.width - Kirigami.Units.gridUnit * 4
            anchors.centerIn: parent
            text: _tr.i18nc("Placeholder message", "No shortcuts found")
            visible: listView.count === 0
        }
    }

    footer: QQC.ToolBar {
        padding: 0

        contentItem: QQC.DialogButtonBox {
            padding: Kirigami.Units.largeSpacing
            standardButtons: QQC.Dialog.Save | QQC.Dialog.Reset

            onAccepted: {
                root.model.save()
                root.closeDialog();
            }
            onReset: root.model.resetAll()
        }
    }
}
