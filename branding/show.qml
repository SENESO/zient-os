import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        interval: 6000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0F172A"
            Column {
                anchors.centerIn: parent
                spacing: 16
                Text {
                    text: "Welcome to Zient OS"
                    color: "#F8FAFC"
                    font.pixelSize: 32
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Windows simplicity · macOS polish · Linux power — zero terminal required."
                    color: "#06B6D4"
                    font.pixelSize: 16
                    horizontalAlignment: Text.AlignHCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0F172A"
            Column {
                anchors.centerIn: parent
                spacing: 16
                Text {
                    text: "Run Windows Apps & Games"
                    color: "#F8FAFC"
                    font.pixelSize: 30
                    font.bold: true
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Double-click .exe and .msi files with Zient Bridge, Proton-GE, DXVK, and Steam."
                    color: "#94A3B8"
                    font.pixelSize: 16
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0F172A"
            Column {
                anchors.centerIn: parent
                spacing: 16
                Text {
                    text: "Safe Dual Boot & Restore Points"
                    color: "#F8FAFC"
                    font.pixelSize: 30
                    font.bold: true
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Keep Windows alongside Zient OS and roll back anytime with automatic snapshots."
                    color: "#94A3B8"
                    font.pixelSize: 16
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }
}
