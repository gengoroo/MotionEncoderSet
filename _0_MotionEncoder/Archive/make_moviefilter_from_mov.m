function [MOV_onoff, Info] = make_moviefilter_from_mov(DataBase_filter, Points_Traj_ref_pair, Points_Traj_found_pair, margin_start, margin_stop)

    MOV_onoff = [];
    Info = [];

    fn_fn_mov_full = DataBase_filter.pn_filter.fn_mov_full{1};
    MOV_avi = read(VideoReader(fn_fn_mov_full));

    for id_pair = 1:numel(Points_Traj_ref_pair)

        List_z_ref = Points_Traj_ref_pair(id_pair).pos(:,3);
        z_peak_1st = Points_Traj_found_pair(id_pair).peak;
        z_peak_2nd = Points_Traj_ref_pair(id_pair).peak;

        z_start = z_peak_1st - margin_start;
        z_stop = z_peak_2nd + margin_stop;

        Cen = Points_Traj_ref_pair(id_pair).pos(find(List_z_ref==z_peak_2nd),1:2);
        Cen = round(Cen);
        sigma_ori = Points_Traj_ref_pair(id_pair).Scale(find(List_z_ref==z_peak_2nd))*1.5;
        halfside = round(sigma_ori*4);%ONOFFの、全フレームの最大の４σ
        %halfside = round(sigma_ori*8);%ONOFFの、全フレームの最大の8σ

        MOV_crop = crop_movie(MOV_avi, Cen, halfside, z_start, z_stop);
        BG = median(MOV_crop(:));

        %MOV_onoff{id_pair} = (double(MOV_crop) - double(BG))/255;%uint8は正の値のみ
        MOV_onoff{id_pair} = (double(MOV_crop))/255;%uint8は正の値のみ

        Info.pix_max(id_pair) = max(max(max(MOV_onoff{id_pair})));
        Info.pix_min(id_pair) = min(min(min(MOV_onoff{id_pair})));
        Info.size(id_pair,:) = size(MOV_onoff{id_pair});

    end

end
function MOV_crop = crop_movie(MOV_avi, Cen, halfside, z_start, z_stop)
    % 出力配列（余白は0）
    sz = 2*halfside + 1;
    MOV_crop = zeros(sz, sz, z_stop-z_start+1, class(MOV_avi));
    
    % 元画像上の切り出し範囲
    y1 = Cen(1) - halfside;
    y2 = Cen(1) + halfside;
    x1 = Cen(2) - halfside;
    x2 = Cen(2) + halfside;
    
    % 元画像サイズ
    [H,W,~] = size(MOV_avi);
    
    % 元画像内に存在する範囲
    ys = max(1, y1);
    ye = min(H, y2);
    xs = max(1, x1);
    xe = min(W, x2);
    
    % 切り出し画像内での対応位置
    ys_out = ys - y1 + 1;
    ye_out = ye - y1 + 1;
    xs_out = xs - x1 + 1;
    xe_out = xe - x1 + 1;
    
    % コピー
    MOV_crop(ys_out:ye_out, xs_out:xe_out, :) = ...
        MOV_avi(ys:ye, xs:xe, z_start:z_stop);
end

