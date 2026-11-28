from kittens.tui.handler import result_handler
from kitty.fast_data_types import os_window_has_background_image


def main(args):
    pass


@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss):
    window = boss.window_id_map.get(target_window_id)
    if window is None:
        return

    image = 'none' if os_window_has_background_image(window.os_window_id) else '0'
    boss.call_remote_control(window, ('set-background-image', f'--match=id:{window.id}', image))
