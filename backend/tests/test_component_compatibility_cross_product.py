"""Exhaustive cross-product checks for curated desktop compatibility rules."""

from dataclasses import dataclass
from itertools import count, product

from app.models.catalog import ProductCategory
from app.services.compatibility import evaluate_build


@dataclass
class FakePart:
    id: int
    category: ProductCategory
    brand: str
    model: str
    name: str
    specs: dict


_ids = count(1)


def _part(category: ProductCategory, model: str, specs: dict) -> FakePart:
    return FakePart(
        id=next(_ids),
        category=category,
        brand="Matrix",
        model=model,
        name=f"Matrix {model}",
        specs=specs,
    )


def test_all_curated_component_variant_combinations_match_compatibility_rules() -> None:
    cpus = [
        (
            _part(ProductCategory.CPU, "AM4 CPU", {"socket": "AM4", "memory": "DDR4", "tdp": 65}),
            "AM4",
            "DDR4",
            65,
        ),
        (
            _part(
                ProductCategory.CPU,
                "AM5 CPU",
                {"socket": "AM5", "memory": "DDR5", "power_draw_w": "105 W"},
            ),
            "AM5",
            "DDR5",
            105,
        ),
        (
            _part(
                ProductCategory.CPU,
                "LGA1700 CPU",
                {"socket": "LGA1700", "memory": "DDR5", "wattage": 125},
            ),
            "LGA1700",
            "DDR5",
            125,
        ),
    ]
    boards = [
        (
            _part(
                ProductCategory.MOTHERBOARD,
                "AM4 mATX",
                {
                    "socket": "AM4",
                    "memory": "DDR4",
                    "form_factor": "MATX",
                    "m2_slots": 1,
                    "sata_ports": 4,
                    "power_draw_w": 45,
                },
            ),
            "AM4",
            "DDR4",
            "MATX",
            1,
            4,
        ),
        (
            _part(
                ProductCategory.MOTHERBOARD,
                "AM5 ATX",
                {
                    "socket": "AM5",
                    "memory": "DDR5",
                    "form_factor": "ATX",
                    "m2_slots": 0,
                    "sata_ports": 0,
                    "power_draw_w": 45,
                },
            ),
            "AM5",
            "DDR5",
            "ATX",
            0,
            0,
        ),
        (
            _part(
                ProductCategory.MOTHERBOARD,
                "LGA1700 ATX",
                {
                    "socket": "LGA1700",
                    "memory": "DDR4",
                    "form_factor": "ATX",
                    "m2_slots": 2,
                    "sata_ports": 4,
                    "power_draw_w": 45,
                },
            ),
            "LGA1700",
            "DDR4",
            "ATX",
            2,
            4,
        ),
        (
            _part(
                ProductCategory.MOTHERBOARD,
                "AM5 ITX",
                {
                    "socket": "AM5",
                    "memory": "DDR5",
                    "form_factor": "ITX",
                    "m2_slots": 1,
                    "sata_ports": 2,
                    "power_draw_w": 45,
                },
            ),
            "AM5",
            "DDR5",
            "ITX",
            1,
            2,
        ),
    ]
    rams = [
        (_part(ProductCategory.RAM, "DDR4 RAM", {"type": "DDR4", "power_draw_w": 10}), "DDR4"),
        (_part(ProductCategory.RAM, "DDR5 RAM", {"type": "DDR5", "power_draw_w": 10}), "DDR5"),
    ]
    gpus = [
        (
            _part(
                ProductCategory.GPU,
                "Short 8-pin GPU",
                {"tdp": 70, "length_mm": 200, "required_power_connectors": "1 x 8-pin"},
            ),
            70,
            200,
            0,
            {"8pin": 1},
        ),
        (
            _part(
                ProductCategory.GPU,
                "Long 8-pin GPU",
                {
                    "power_draw_w": 180,
                    "length_mm": 320,
                    "minimum_psu_w": 550,
                    "required_power_connectors": "2 x 8-pin",
                },
            ),
            180,
            320,
            550,
            {"8pin": 2},
        ),
        (
            _part(
                ProductCategory.GPU,
                "Reference 16-pin GPU",
                {
                    "tdp_reference_w": 300,
                    "length_mm": 380,
                    "minimum_psu_w": 750,
                    "required_power_connectors": "1 x 12VHPWR",
                },
            ),
            300,
            380,
            750,
            {"12vhpwr": 1},
        ),
    ]
    storages = [
        (_part(ProductCategory.STORAGE, "NVMe", {"interface": "NVMe", "tdp": 8}), "NVME"),
        (_part(ProductCategory.STORAGE, "SATA", {"interface": "SATA", "tdp": 8}), "SATA"),
    ]
    cases = [
        (
            _part(
                ProductCategory.CASE,
                "Large case",
                {
                    "supported_form_factors": ["ITX", "MATX", "ATX"],
                    "max_gpu_mm": 400,
                    "max_cooler_mm": 180,
                    "power_draw_w": 0,
                },
            ),
            {"ITX", "MATX", "ATX"},
            400,
            180,
        ),
        (
            _part(
                ProductCategory.CASE,
                "Compact case",
                {
                    "supported_form_factors": ["ITX"],
                    "max_gpu_mm": 250,
                    "max_cooler_mm": 150,
                    "power_draw_w": 0,
                },
            ),
            {"ITX"},
            250,
            150,
        ),
        (
            _part(
                ProductCategory.CASE,
                "Mid case",
                {
                    "supported_form_factors": ["ITX", "MATX"],
                    "max_gpu_mm": 320,
                    "max_cooler_mm": 165,
                    "power_draw_w": 0,
                },
            ),
            {"ITX", "MATX"},
            320,
            165,
        ),
    ]
    coolers = [
        (
            _part(
                ProductCategory.COOLER,
                "AM4 low-capacity cooler",
                {"sockets": "AM4", "tdp_rating": 65, "height_mm": 150, "power_draw": 10},
            ),
            {"AM4"},
            65,
            150,
        ),
        (
            _part(
                ProductCategory.COOLER,
                "AM5 and Intel cooler",
                {
                    "sockets": "AM5,LGA1700",
                    "tdp_rating": 150,
                    "height_mm": 165,
                    "power_draw": 10,
                },
            ),
            {"AM5", "LGA1700"},
            150,
            165,
        ),
        (
            _part(
                ProductCategory.COOLER,
                "Universal high-capacity cooler",
                {
                    "sockets": "AM4,AM5,LGA1700",
                    "tdp_rating": 250,
                    "height_mm": 180,
                    "power_draw": 10,
                },
            ),
            {"AM4", "AM5", "LGA1700"},
            250,
            180,
        ),
    ]
    psus = [
        (
            _part(
                ProductCategory.PSU,
                "300W PSU",
                {"wattage": 300, "available_pcie_connectors": "1 x 8-pin"},
            ),
            300,
            {"8pin": 1},
        ),
        (
            _part(
                ProductCategory.PSU,
                "550W PSU",
                {"power_w": 550, "available_pcie_connectors": "2 x 8-pin"},
            ),
            550,
            {"8pin": 2},
        ),
        (
            _part(
                ProductCategory.PSU,
                "750W PSU",
                {"watts": 750, "available_pcie_connectors": "1 x 12VHPWR"},
            ),
            750,
            {"12vhpwr": 1},
        ),
        (
            _part(
                ProductCategory.PSU,
                "1000W PSU",
                {"watt": 1000, "available_pcie_connectors": "1 x 16-pin"},
            ),
            1000,
            {"12vhpwr": 1},
        ),
    ]

    scenarios = product(cpus, boards, rams, gpus, storages, cases, coolers, psus)
    for cpu, board, ram, gpu, storage, case, cooler, psu in scenarios:
        cpu_part, cpu_socket, cpu_memory, cpu_power = cpu
        board_part, board_socket, board_memory, form_factor, m2_slots, sata_ports = board
        ram_part, ram_memory = ram
        gpu_part, gpu_power, gpu_length, gpu_psu_floor, gpu_connectors = gpu
        storage_part, storage_interface = storage
        case_part, supported_forms, max_gpu, max_cooler = case
        cooler_part, cooler_sockets, cooler_power, cooler_height = cooler
        psu_part, psu_wattage, available_connectors = psu
        selected = [
            cpu_part,
            board_part,
            ram_part,
            gpu_part,
            storage_part,
            case_part,
            cooler_part,
            psu_part,
        ]

        expected_errors = set()
        if cpu_socket != board_socket:
            expected_errors.add("CPU_SOCKET_MISMATCH")
        if board_memory != ram_memory:
            expected_errors.add("RAM_TYPE_MISMATCH")
        if board_memory != cpu_memory:
            expected_errors.add("CPU_MEMORY_MISMATCH")
        if form_factor not in supported_forms:
            expected_errors.add("CASE_FORM_FACTOR_MISMATCH")
        if gpu_length > max_gpu:
            expected_errors.add("GPU_TOO_LONG")
        if cpu_socket not in cooler_sockets:
            expected_errors.add("COOLER_SOCKET_MISMATCH")
        if cooler_height > max_cooler:
            expected_errors.add("COOLER_TOO_TALL")
        if cooler_power < cpu_power:
            expected_errors.add("COOLER_UNDERSIZED")
        if storage_interface == "NVME" and m2_slots <= 0:
            expected_errors.add("STORAGE_NO_M2")
        if storage_interface == "SATA" and sata_ports <= 0:
            expected_errors.add("STORAGE_NO_SATA")
        if any(available_connectors.get(key, 0) < amount for key, amount in gpu_connectors.items()):
            expected_errors.add("PSU_CONNECTOR_MISMATCH")

        load_w = cpu_power + gpu_power + 75 + 45 + 10 + 0 + 10 + 8
        calculated_psu_w = max(300, ((load_w * 13 + 499) // 500) * 50)
        recommended_psu_w = max(calculated_psu_w, gpu_psu_floor)
        if psu_wattage < recommended_psu_w:
            expected_errors.add("PSU_UNDERSIZED")

        report = evaluate_build(selected)
        actual_errors = {issue.code for issue in report.issues if issue.severity == "error"}
        assert actual_errors == expected_errors, (
            f"unexpected compatibility result for {[part.model for part in selected]}: "
            f"expected {sorted(expected_errors)}, got {sorted(actual_errors)}"
        )
        assert report.compatible is (not expected_errors)
        assert report.complete is True
        assert report.estimated_load_w == load_w
        assert report.recommended_psu_w == recommended_psu_w


def test_every_component_presence_subset_is_safe_and_reports_completeness() -> None:
    required_parts = [
        _part(
            ProductCategory.CPU,
            "AM4 CPU",
            {"socket": "AM4", "memory": "DDR4", "tdp": 65, "integrated_graphics": False},
        ),
        _part(
            ProductCategory.MOTHERBOARD,
            "AM4 mATX",
            {
                "socket": "AM4",
                "memory": "DDR4",
                "form_factor": "MATX",
                "m2_slots": 1,
                "sata_ports": 4,
            },
        ),
        _part(ProductCategory.RAM, "DDR4 RAM", {"type": "DDR4"}),
        _part(
            ProductCategory.GPU,
            "Short GPU",
            {"tdp": 70, "length_mm": 200, "required_power_connectors": "1 x 8-pin"},
        ),
        _part(ProductCategory.STORAGE, "NVMe", {"interface": "NVMe"}),
        _part(
            ProductCategory.CASE,
            "Large case",
            {
                "supported_form_factors": ["ITX", "MATX", "ATX", "EATX"],
                "max_gpu_mm": 400,
                "max_cooler_mm": 180,
            },
        ),
        _part(ProductCategory.PSU, "550W PSU", {"wattage": 550}),
        _part(
            ProductCategory.COOLER,
            "AM4 cooler",
            {"sockets": "AM4", "tdp_rating": 100, "height_mm": 150},
        ),
    ]
    required_categories = {
        ProductCategory.CPU,
        ProductCategory.MOTHERBOARD,
        ProductCategory.RAM,
        ProductCategory.GPU,
        ProductCategory.STORAGE,
        ProductCategory.CASE,
        ProductCategory.PSU,
    }

    for mask in range(1 << len(required_parts)):
        selected = [part for index, part in enumerate(required_parts) if mask & (1 << index)]
        selected_categories = {part.category for part in selected}
        missing_categories = required_categories - selected_categories

        report = evaluate_build(selected)

        assert report.compatible is True
        assert report.complete == (not missing_categories)
        assert sum(issue.code == "MISSING_COMPONENT" for issue in report.issues) == len(
            missing_categories
        )
