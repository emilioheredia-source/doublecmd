{
   Double Commander
   -------------------------------------------------------------------------
   Keeps the focused button visible with GTK2 themes that hide the focus frame
}

unit uGtk2ButtonFocus;

{$mode objfpc}{$H+}

interface

{en
   Some themes (Breeze) set the width of the focus frame to zero, so a dialog
   seems to ignore Tab and the arrow keys. Gives every button a thin frame in
   that case. Themes that draw their own are left alone.
   Call it after Application.Initialize and before any form is created.
}
procedure ShowButtonFocusFrame;

implementation

uses
  Glib2, Gtk2;

const
  FocusFrameStyle =
    'style "dc-button-focus" {'                        + LineEnding +
    '  GtkWidget::focus-line-width = 1'                + LineEnding +
    '  GtkWidget::focus-line-pattern = "\1\1"'         + LineEnding +
    '  GtkWidget::focus-padding = 0'                   + LineEnding +
    '}'                                                + LineEnding +
    'widget_class "*<GtkButton>*" style:highest "dc-button-focus"';

function ThemeHidesFocusFrame: Boolean;
var
  Window, Button: PGtkWidget;
  LineWidth: TGValue;
begin
  LineWidth:= Default(TGValue);
  g_value_init(@LineWidth, G_TYPE_INT);
  // GTK applies the theme only to a button that is inside a window
  Window:= gtk_window_new(GTK_WINDOW_TOPLEVEL);
  Button:= gtk_button_new;
  gtk_container_add(PGtkContainer(Window), Button);
  gtk_widget_ensure_style(Button);
  gtk_widget_style_get_property(Button, 'focus-line-width', @LineWidth);
  Result:= g_value_get_int(@LineWidth) = 0;
  gtk_widget_destroy(Window);
  g_value_unset(@LineWidth);
end;

procedure ShowButtonFocusFrame;
begin
  if ThemeHidesFocusFrame then
    gtk_rc_parse_string(FocusFrameStyle);
end;

end.
