rule detect_gstrip {
    strings:
        $str = "hsqwq_wm"
    condition:
        $str
}
